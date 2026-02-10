import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';

const columns = [
  { label: 'Grado', fieldName: 'degree' },
  { label: 'Fase inicial', fieldName: 'inicial', type: 'currency' },
  { label: 'Fase RP', fieldName: 'rp', type: 'currency' },
  { label: 'Fase sentencia', fieldName: 'sentencia', type: 'currency' },
  { label: 'Fase TSJ', fieldName: 'tsj', type: 'currency' }
];


export default class CalculatorFees extends LightningElement {
  @api recordId;
  columns = columns;

  @wire(getRecord, {
    recordId: '$recordId',
    fields: [
      'InternalUsersCalculatorInterview__c.Contingencia__c',
      'InternalUsersCalculatorInterview__c.ResultadoGi__c',
      'InternalUsersCalculatorInterview__c.ResultadoIpa__c',
      'InternalUsersCalculatorInterview__c.ResultadoIpt__c'
    ]
  })
  wiredInterview;

  get phases() {
    return [
      { label: 'Inicial', value: 0.2, fieldName: 'inicial' },
      { label: 'RP', value: 0.22, fieldName: 'rp' },
      { label: 'Sentencia', value: 0.24, fieldName: 'sentencia' },
      { label: 'TSJ', value: 0.26, fieldName: 'tsj' }
    ];
  }

  get annualPayments() {
    switch (this.wiredInterview?.data?.fields['Contingencia__c']?.value) {
      case '02':
      case '03':
        return 14;
      case '01':
      case '04':
        return 12;

      default:
        return 0;
    }
  }

  get data() {
    let rows = [];

    rows.push(
      this.phases.reduce(
        (acc, phase) => {
          acc[phase.fieldName] = Math.max(this.wiredInterview?.data?.fields['ResultadoGi__c']?.value * phase.value * this.annualPayments, 2000);
          return acc;
        },
        { degree: 'GI' }
      )
    );

    rows.push(
      this.phases.reduce(
        (acc, phase) => {
          acc[phase.fieldName] = Math.max(this.wiredInterview?.data?.fields['ResultadoIpa__c']?.value * phase.value * this.annualPayments, 2000);
          return acc;
        },
        { degree: 'IPA' }
      )
    );

    rows.push(
      this.phases.reduce(
        (acc, phase) => {
          acc[phase.fieldName] = Math.max(this.wiredInterview?.data?.fields['ResultadoIpt__c']?.value * phase.value * this.annualPayments, 2000);
          return acc;
        },
        { degree: 'IPT' }
      )
    );

    return rows;
  }
}