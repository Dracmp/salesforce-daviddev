import { LightningElement, api, wire, track } from 'lwc';
import getInterview from '@salesforce/apex/InternalUsersCalculatorInterviewService.getInterviewAndSalaries';
import saveTable from '@salesforce/apex/InternalUsersCalculatorInterviewService.saveSalaries';
import getIndexes from '@salesforce/apex/IpcService.getPricesIndexes';

const columns = [
  { label: 'Año', fieldName: 'Anyo__c', type: 'number' },
  { label: 'Mes', fieldName: '_month', type: 'text' },
  { label: 'Base Cotización Nominal', fieldName: 'Salario__c', type: 'currency', editable: true },
  { label: 'IPC', fieldName: 'Ipc__c', type: 'number' },
  { label: 'Base Cotización Actualizada', fieldName: 'baseCotizacion', type: 'currency' }
];

class TableRow {
  constructor(id, index, period, ipc) {
    this.Anyo__c = period.getFullYear();
    this.Month__c = `${(period.getMonth() + 1).toString().padStart(2, '0')}`;
    this.Salario__c = 0;
    this.CalculatorInterviewId__c = null;
    this.ExternalId__c = id;
    this.Ipc__c = ipc;
    this._key = `key-${index}`;
    this._month = this.capitalizeFirstLetter(period.toLocaleString('es-ES', { month: 'long' }));
    this._index = index;
    this._multiplier = 1;
    this._min = 500;
    this._max = 0;
    this._hasReducedMinimum = false;
  }

  get baseCotizacion() {
    return this.Salario__c ? this._multiplier * this.Salario__c : this._hasReducedMinimum ? 0.5 * this._min : this._min;
  }

  capitalizeFirstLetter(word) {
    return word.charAt(0).toUpperCase() + word.slice(1);
  }
}

export default class CalculatorSalaryTable extends LightningElement {
  @api recordId;
  columns = columns;
  @track data = [];
  error;
  isLoading = false;

  @wire(getInterview, {
    interviewId: '$recordId'
  })
  wiredInterview({ error, data }) {
    if (data) {
      let rows = data[0].CarenciaGenerica__c * 12;
      let salaries = [];

      let existingSalaries = new Map();

      if (data[0].hasOwnProperty('BasesCotizacion__r')) {
        data[0].BasesCotizacion__r.forEach((bc) => {
          existingSalaries.set(bc.ExternalId__c, bc);
        });
      }

      getIndexes({
        endDate: data[0].FechaHechoCausante__c,
        years: data[0].CarenciaGenerica__c
      }).then((result) => {
        let indexes = new Map();

        [...result].forEach((index) => {
          let _id = `${this.recordId}_${index.Anyo__c}_${index.Mes__c}`;
          indexes.set(_id, index);
        });

        for (let i = 0; i < rows; i++) {
          let endDate = new Date(data[0].FechaHechoCausante__c);
          let firstDay = new Date(endDate.getFullYear(), endDate.getMonth(), 1);
          let period = new Date(firstDay.setMonth(firstDay.getMonth() - i));
          let _id = `${this.recordId}_${period.getFullYear()}_${(period.getMonth() + 1).padStart(2, '0')}`;

          salaries.push(new TableRow(_id, i, period, indexes.get(_id)?.Valor__c));

          salaries.forEach((salary) => {
            salary.CalculatorInterviewId__c = this.recordId;

            if (existingSalaries.has(salary.ExternalId__c)) {
              salary.Salario__c = existingSalaries.get(salary.ExternalId__c).Salario__c || 0;
            }

            if (salary._index > 23) {
              let multiplier = salaries[23].Ipc__c / salary.Ipc__c;
              salary._multiplier = multiplier > 1 ? multiplier : 1;
            }
          });

          this.calculateLaguna(salaries);
        }

        this.data = salaries;
        this.error = undefined;
      });
    }

    if (error) {
      this.error = error;
    }
  }

  handleCellChange(event) {
    let draftValues = event.detail.draftValues;
    if (draftValues.length) {
      let data = [...this.data];
      let row = draftValues[0]._key.replace('key-', '');
      data[row].Salario__c = Number(draftValues[0]?.Salario__c || 0);
      this.calculateLaguna(data);
      this.data = data;
    }

    console.log(JSON.stringify(event.detail));
  }

  calculateLaguna(data) {
    data.forEach(line => {
      line._hasReducedMinimum = false;
    });
    
    data.filter(line => {
      return !line.Salario__c;
    }).slice(50).forEach(line => {
      data[line._index]._hasReducedMinimum = true;
    });
  }

  handleCancel() {
    window.location.reload(true);
  }

  handleSave() {
    this.isLoading = true;
    this.template.querySelector("lightning-datatable").draftValues = [];

    this.data.forEach(row => {
      row.BaseCotizacion__c = row.baseCotizacion;
    })

    saveTable({ salaries: this.data })
      .then(() => {
        this.isLoading = false;
      })
      .catch((error) => {
        console.error(error);
      });
  }
}