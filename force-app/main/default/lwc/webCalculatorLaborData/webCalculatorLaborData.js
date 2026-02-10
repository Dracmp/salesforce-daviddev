import { LightningElement, api, wire } from "lwc";
import getMinDate from '@salesforce/apex/WebCalculatorIpController.getDaysFromToday';
import findCuantiasMax from '@salesforce/apex/WebCalculatorIpController.getCuantiasMax';
import findCuantiasMin from '@salesforce/apex/WebCalculatorIpController.getCuantiasMin';
import findPlazo from '@salesforce/apex/WebCalculatorIpController.getPlazo';

export default class WebCalculatorLabourData extends LightningElement {
    @api form;    
    @api getStep;
    newStep;    

    showBuyerPersona = true;
    showRegimenCotizado = false;showIngresosSalariales = false;showsituationActual = false;
    showQuestionsIncapacidad = false;showQuestionsResolucion = false;showConsecuenciaAccidente = false;   
    showGradoActual = false;showGradoOriginal = false;
    showSalaryOne = false;showSalaryAll = false;
    showFechaBajaMedica = false;showFechaParo = false;showFechaAccidente = false;showFechaNotificacion = false;

    degreeOptions = [
        { label: 'Incapacidad Total', value: 'IPT' },
        { label: 'Incapacidad Total Cualificada', value: 'IPTC' },
        { label: 'Incapacidad Absoluta', value: 'IPA' },
        { label: 'Gran Invalidez', value: 'GI' },
        { label: 'Ninguno', value: 'Ninguno' }     
      ];    
    
    @wire(getMinDate, { days: -730 })
    minFechaBajaMedica;
    @wire(findCuantiasMax)
    cuantiasMaximas;    
    @wire(findCuantiasMin)
    cuantiasMinimas;

    renderedCallback() {
      switch (this.getStep) {
        case 3:
          switch (this.newStep) {
            case 31:
              this.showQuestionsIncapacidad = this.showConsecuenciaAccidente = this.showFechaNotificacion = this.showGradoActual = false;
              this.showBuyerPersona = true;
              break;
            case 32:
              this.showQuestionsResolucion = this.showGradoActual = this.showGradoOriginal = false;
              this.showBuyerPersona = true;
              break;
          }         
          break;
        case 32:
          this.showBuyerPersona = this.showFechaNotificacion = this.showGradoActual = this.showGradoOriginal = false;
          this.showQuestionsResolucion = true;
          if(this.newStep == 33){
            this.newStep = 32; 
            this.updateStep();
          } 
          break;
        case 5:
          this.showBuyerPersona = this.showIngresosSalariales = false;
          this.showRegimenCotizado = true;
          break;  
        case 6:
          this.showBuyerPersona = this.showRegimenCotizado =  this.showsituationActual = false;
          this.showIngresosSalariales = true;
          break;
        case 7:
          this.showBuyerPersona = this.showIngresosSalariales = false;
          this.showsituationActual = true;
          break;
      }

      switch (this.form.RegimenCotizado) {
        case '01':
          if(this.template.querySelector('[data-id="regimenGeneral"]')) this.template.querySelector('[data-id="regimenGeneral"]').classList.add('regimen-selected');
          break;
        case '02':
          if(this.template.querySelector('[data-id="retaAutonomo"]')) this.template.querySelector('[data-id="retaAutonomo"]').classList.add('regimen-selected');
          break;
        case '03':
          if(this.template.querySelector('[data-id="trabajadoresHogar"]')) this.template.querySelector('[data-id="trabajadoresHogar"]').classList.add('regimen-selected');
          break;
        case '04':
          if(this.template.querySelector('[data-id="regimenMar"]')) this.template.querySelector('[data-id="regimenMar"]').classList.add('regimen-selected');
          break;
        case '05':
          if(this.template.querySelector('[data-id="clasesPasivas"]')) this.template.querySelector('[data-id="clasesPasivas"]').classList.add('regimen-selected');
          break;
        default:
          break;
      }

      switch (this.form.situationLaboral) {
        case '01':
          if (this.template.querySelector("input[value='bajaMedica']")) this.template.querySelector("input[value='bajaMedica']").checked = true;
          this.showFechaBajaMedica = true;
          break;
        case '02':
          if (this.template.querySelector("input[value='trabajando']")) this.template.querySelector("input[value='trabajando']").checked = true;
          break;
        case '03':
          if (this.template.querySelector("input[value='paro']")) this.template.querySelector("input[value='paro']").checked = true;
          this.showFechaParo = true;
          break;
        default:
          break;
      }

      if(this.form.SalarioBrutoUtimoAnyo){
        if(this.template.querySelector('[data-id="yesSalary"]')) this.template.querySelector('[data-id="yesSalary"]').classList.add('salary-selected');
        this.showSalaryOne = true;
      }
      if(this.form.SalarioBrutoUltimosAnyos){
        if(this.template.querySelector('[data-id="noSalary"]')) this.template.querySelector('[data-id="noSalary"]').classList.add('salary-selected');
        this.showSalaryAll = true;
      }
      this.template.querySelectorAll('input[type="radio"]:checked').forEach((input) => {
        const label = input.closest('label');
          if (label) label.classList.add('selected');
      });
    }

    handleChange(event) {
      this.showPlazo = this.calculePlazo = false;
      const _form = { ...this.form };
      const _table = Array.from(this.table);
      const fieldName = event.currentTarget.dataset.name;
      const value =
        event.currentTarget.value && event.currentTarget.value.trim().length > 0
          ? event.currentTarget.value.trim()
          : null;
      let today = new Date();let today2 = new Date();
      switch (fieldName) {
        case 'fechaNotificacion':         
          _form.FechaNotificacion = value;
          if(value != null){
            today.setDate(today.getDate() - 30);
            if(new Date(value)>=today){
              this.calculePlazo = true;
              if(this.newStep == 31 && _form.BuyerPersona == null) _form.BuyerPersona = 'persona_9';
              if(this.newStep == 33 && _form.BuyerPersona == null) _form.BuyerPersona = 'persona_8';
            }else{
              if(this.newStep == 31 && _form.BuyerPersona == null) _form.BuyerPersona = 'persona_3';
              if(this.newStep == 33 && _form.BuyerPersona == null) _form.BuyerPersona = 'persona_1';
            }
          }         
          break; 
        case 'ActualIPGrade':
          _form.ActualIPGrade = value;
          break;
        case 'OriginalIPGrade':
          _form.OriginalIPGrade = value;
          break;       
        case 'fechaAccidente':
          _form.FechaAccidente = value;
          break;
        case 'profession':
          _form.Profession = value;
          break;
        case 'workingYears':
          _form.AnyosCotizados = value;
          break;
        case 'workingYearsLastTenYears':
          _form.AnyosCotizadosUltimosDiez = value;
          break;
        case 'lastYearSalary':
          _form.SalarioBrutoUtimoAnyo = value;
          _form.BaseReguladora = value / 14;
          break;
        case 'salary':
          const index = event.currentTarget.dataset.index;
          _table[index].salary = Number(value);
          _form.SalarioBrutoUltimosAnyos = JSON.stringify(_table, null, 2);
          _form.BaseReguladora = _table.reduce((accumulator, item) => {
                                        return accumulator + item.salary;
                                      }, 0) / (this.carenciaGenerica * 14);
          break;
        case 'fechaBajaMedica':
          _form.FechaBajaMedica = value;
          let dateBaja = new Date(value);
          dateBaja.setDate(dateBaja.getDate() + 545);
          _form.ProbablyDate = dateBaja;
          today.setDate(today.getDate()-90);
          today2.setDate(today.getDate()-500);

          if(new Date(value)>today){
            _form.Segmento = 'ShortLeave';
          }else if(new Date(value)<today2){
            _form.Segmento = 'LongLeave';
          }else{
            _form.Segmento = 'NoAnswer';
          }
          break;
        case 'fechaParo':
          _form.Fecha_Paro = value;
          break;
        default:
          break;
      }

      this.updateForm(_form);

      if((this.form.BaseReguladora*14)>16539 && this.edadJubilacionOrdinaria != null && this.form.Intention != null) this.calculateResults();
      if(this.calculePlazo) this.initializePlazo(this.form.FechaNotificacion);
    }    
  
    handleSelection(event) {
      const option = event.currentTarget.value;
      const _form = { ...this.form };
      const selectedInput = event.currentTarget;
      const inputName = selectedInput.name;
      const allInputs = this.template.querySelectorAll(`input[name="${inputName}"]`);
      allInputs.forEach(input => {
          const label = input.closest('label');
          if (label) {
              label.classList.remove('selected');
          }
      });
      const selectedLabel = selectedInput.closest('label');
      if (selectedLabel) {
          selectedLabel.classList.add('selected');
      }

      switch (option) {
        case 'solicitarIncapacidad':
          this.showBuyerPersona = this.showPlazo = false;
          this.showQuestionsIncapacidad = true;
          this.newStep = 31;          
          _form.Accidente = _form.FechaAccidente = _form.ActualIPGrade =_form.OriginalIPGrade = _form.FechaNotificacion = _form.Plazo = _form.PlazoFormated = null;
          _form.inicioExpediente = _form.denegadoIncapacidad = _form.ipReconocida = _form.rebajadoIP = null;
          this.showConsecuenciaAccidente = this.showFechaAccidente = this.showFechaNotificacion = this.showGradoActual = false;
          break;
        case 'notificadoResolucion':
          this.showBuyerPersona = this.showPlazo = false;
          this.showQuestionsResolucion = true;
          this.newStep = 32;
          _form.Accidente = _form.FechaAccidente = _form.ActualIPGrade = _form.FechaNotificacion = _form.Plazo = _form.PlazoFormated = _form.gradoIncapacidad = null;
          this.showConsecuenciaAccidente = this.showFechaAccidente = this.showFechaNotificacion = this.showGradoActual = false;
          break; 
        case 'gradoIncapacidad':
          this.showConsecuenciaAccidente = this.showFechaAccidente = false;
          this.showFechaNotificacion = this.showGradoActual = true;
          _form.gradoIncapacidad = true;
          _form.Accidente = _form.FechaAccidente = null;
          break;  
        case 'noGradoIncapacidad':
          this.showFechaNotificacion = this.showGradoActual = false;
          _form.gradoIncapacidad = false;
          _form.ActualIPGrade = _form.FechaNotificacion = _form.Plazo = _form.PlazoFormated = null;
          this.showConsecuenciaAccidente = true;
          break;    
        case 'laboralAccidente':
          this.showConsecuenciaAccidente = this.showFechaAccidente = true;
          _form.Accidente = 'Sí';
          _form.BuyerPersona = 'persona_11';
          break;  
        case 'noLaboralAccidente':
          this.showFechaAccidente = false;
          this.showConsecuenciaAccidente = true;
          _form.Accidente = 'No';
          _form.BuyerPersona = 'persona_1';
          break;   
        case 'denegadoIncapacidad':
          this.showPlazo = this.showGradoActual = this.showGradoOriginal = this.showQuestionsResolucion = false;
          this.showFechaNotificacion = true;
          this.newStep = 33;
          _form.denegadoIncapacidad = true;
          _form.Plazo = _form.PlazoFormated = null;
          _form.ipReconocida = _form.rebajadoIP = _form.inicioExpediente = null;
          _form.ActualIPGrade =_form.OriginalIPGrade = _form.FechaNotificacion = _form.BuyerPersona = null;
          break;  
        case 'ipReconocida':
          this.showPlazo = this.showQuestionsResolucion = this.showsGradoOriginal = false;
          this.showFechaNotificacion = this.showGradoActual = true;
          this.newStep = 33;
          _form.ipReconocida = true;
          _form.Plazo = _form.PlazoFormated = null;
          _form.ActualIPGrade =_form.OriginalIPGrade = _form.FechaNotificacion = null;
          _form.denegadoIncapacidad = _form.rebajadoIP = _form.inicioExpediente = null;
          _form.BuyerPersona = 'persona_9';
          break;    
        case 'rebajadoIP':
          this.showPlazo = this.showQuestionsResolucion = false;
          this.showFechaNotificacion = this.showGradoActual = this.showGradoOriginal = true;
          this.newStep = 33;
          _form.rebajadoIP = true;
          _form.Plazo = _form.PlazoFormated = null;
          _form.ActualIPGrade =_form.OriginalIPGrade = _form.FechaNotificacion = null;
          _form.denegadoIncapacidad = _form.ipReconocida = _form.inicioExpediente = null;
          _form.BuyerPersona = 'persona_4';
          break;  
        case 'inicioExpediente':
          this.showPlazo = this.showFechaNotificacion = this.showGradoActual = this.showGradoOriginal = false;
          _form.inicioExpediente = true;
          _form.Plazo = _form.PlazoFormated = null;
          _form.ActualIPGrade =_form.OriginalIPGrade = _form.FechaNotificacion = null;
          _form.denegadoIncapacidad = _form.ipReconocida = _form.rebajadoIP = null;
          _form.BuyerPersona = 'persona_1';
          break; 
        case 'regimenGeneral':
          _form.RegimenCotizado = '01';
          break;
        case 'retaAutonomo':
          _form.RegimenCotizado = '02';
          break;
        case 'trabajadoresHogar':
          _form.RegimenCotizado = '03';
          break;
        case 'regimenMar':
          _form.RegimenCotizado = '04';
          break;
        case 'clasesPasivas':
          _form.RegimenCotizado = '05';
          break;         
        case 'yesSalary':
          this.showSalaryAll = false;
          this.showSalaryOne = true;
          _form.SalarioBrutoUltimosAnyos = null;
          break; 
        case 'noSalary':
          this.showSalaryOne = false;
          this.showSalaryAll = true;
          _form.SalarioBrutoUtimoAnyo = null;
          break;   
        case 'bajaMedica':
          this.showFechaParo = false;
          this.showFechaBajaMedica = true;
          _form.SituacionLaboral = '01';
          _form.Fecha_Paro = null;
          break;
        case 'trabajando':
          this.showFechaBajaMedica = this.showFechaParo = false;
          _form.Segmento = 'Working';
          _form.SituacionLaboral = '02';
          _form.Fecha_Paro = _form.FechaBajaMedica = null;
          break;
        case 'paro':
          this.showFechaBajaMedica = false;
          this.showFechaParo = true;
          _form.SituacionLaboral = '03';
          _form.FechaBajaMedica = null;
          _form.Segmento = 'NoAnswer';
          break;             
        default:
          break;
      }  
      const regimenOptions = [
        'regimenGeneral',
        'retaAutonomo',
        'trabajadoresHogar',
        'regimenMar',
        'clasesPasivas'
      ];

      if (regimenOptions.includes(option)) {
        this.template.querySelectorAll('.regimen-label').forEach(label => {
          label.classList.remove('regimen-selected');
        });

        const selectedLabel = event.currentTarget.closest('.regimen-label');
        if (selectedLabel) {
          selectedLabel.classList.add('regimen-selected');
        }
      }

      const salaryOptions = ['yesSalary', 'noSalary'];

      if (salaryOptions.includes(option)) {
        this.template.querySelectorAll('.salary-label').forEach(label => {
          label.classList.remove('salary-selected');
        });

        const selectedLabel = event.currentTarget.closest('.salary-label');
        if (selectedLabel) {
          selectedLabel.classList.add('salary-selected');
        }
      }

      const situationOptions = ['bajaMedica', 'trabajando', 'paro'];

      if (situationOptions.includes(option)) {
        this.template.querySelectorAll('.situation-label').forEach(label => {
          label.classList.remove('situation-selected');
        });

        const selectedLabel = event.currentTarget.closest('.situation-label');
        if (selectedLabel) {
          selectedLabel.classList.add('situation-selected');
        }
      }

      if(this.newStep == 31 || this.newStep == 32 || this.newStep == 33){
        this.updateStep();
      }          
      this.updateForm(_form);
  }  

  initializePlazo(FechaNotificacion) {
    const _form = { ...this.form };   
    const startDate = FechaNotificacion;
    findPlazo({ startDate: startDate, province: _form.Provincia })
      .then(plazo => {
        let dateFormated = new Date(plazo);       
        _form.PlazoFormated = dateFormated.getDate() + '/' + (dateFormated.getMonth() + 1) + '/' + dateFormated.getFullYear();
        _form.Plazo = plazo;
        this.updateForm(_form);   
        this.showPlazo = true; 
      })
      .catch(error => {
        console.error(error);
      });      
  }

  updateStep(){
    this.dispatchEvent(new CustomEvent('custom', {detail: { newStep: this.newStep }}));
  }

  updateForm(form){
    this.form = form;
    this.dispatchEvent(new CustomEvent('formactualizado', { detail: this.form }));
  }

  calculateResults(){
    const _form = { ...this.form };  

    if(this.form.Intention == 'GI'){
      _form.ResultadoGi = this.importeGranInvalidez;
      _form.JubilacionGI = (this.edadJubilacionOrdinaria-this.form.Edad) * (this.importeGranInvalidez*14);
    }else if(this.form.Intention == 'IPA'){
      _form.ResultadoIpa = this.importeIncapacidadAbsoluta;
      _form.JubilacionIPA = (this.edadJubilacionOrdinaria-this.form.Edad) * (this.importeIncapacidadAbsoluta*14);
    }else if(this.form.Intention == 'IPT'){
      _form.ResultadoIpt = this.importeIncapacidadTotal;
      _form.JubilacionIPT = (this.edadJubilacionOrdinaria-this.form.Edad) * (this.importeIncapacidadTotal*14);
    }else if(this.form.Intention == 'IPP'){
      _form.ResultadoIpp = _form.JubilacionIPP =  this.importeIncapacidadParcial;  
    }       

    this.updateForm(_form);
  }

  get today() {
    const d = new Date();
    return d.toISOString().split('T')[0];
  } 

  get table() {
    if (this.carenciaGenerica) {
      const _table = [];

      for (let i = 0; i < this.carenciaGenerica; i++) {
        _table.push({ year: `Año ${new Date().getFullYear() - i}`, salary: 0 });
      }

      if (this.carenciaGenerica < _table.length) {
        _table[_table.length - 1].year = `${_table[_table.length - 1].year} (últimos ${Math.round(
          (this.carenciaGenerica - Math.floor(this.carenciaGenerica)) * 14
        )} meses)`;
      }

      return this.form.SalarioBrutoUltimosAnyos &&
        JSON.parse(this.form.SalarioBrutoUltimosAnyos).length === this.carenciaGenericaTecho
        ? JSON.parse(this.form.SalarioBrutoUltimosAnyos)
        : _table;
    }
    return [];
  }

  get carenciaGenerica() {
    const edad = this.form.Edad;
    let carenciaGenerica;

    switch (true) {
      case edad >= 16 && edad <= 30:
        carenciaGenerica = (edad - 16) / 3;
        break;
      case edad >= 31 && edad <= 40:
        carenciaGenerica = 5;
        break;
      case edad >= 41 && edad <= 51:
        carenciaGenerica = (edad - 20) / 4;
        break;
      case edad >= 52:
        carenciaGenerica = 8;
        break;

      default:
        break;
    }

    return carenciaGenerica;
  }

  get carenciaGenericaTecho() {
    return this.carenciaGenerica ? Math.ceil(this.carenciaGenerica) : null;
  }

  get maxFechaBajaMedica() {
    return new Date().toISOString().split('T')[0];
  }

  get maxContributionYears() {
    return (this.form.Edad || 16) - 16;
  }

  get messageWhenRangeOverflowWorkingYears() {
    return 'No puedes cotizar más de ' + this.maxContributionYears + ' años.';
  }

  get maxWorkingYearsLastTenYears() {
    return Math.min(this.form.AnyosCotizados || 0, 10);
  }

  get messageWhenRangeOverflowWorkingYearsLastTenYears() {
    return this.form.AnyosCotizadosUltimosDiez > this.form.AnyosCotizados
      ? 'No puedes cotizar más años en los últimos 10 años que en total.'
      : 'El valor máximo permitido es 10.';
  }

  get importeIncapacidadTotal() {
    if (!(this.cuantiasMaximas && this.cuantiasMaximas.data && this.cuantiasMinimas && this.cuantiasMinimas.data)) {
      return undefined;
    }

    let max = this.cuantiasMaximas.data[0].Cuantia__c;
    let min = 0;

    if (this.form.Edad > 64) {
      min = Math.min(...this.cuantiasMinimas.data['Absoluta'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c));
    }

    if (this.form.Edad >= 60 && this.form.Edad <= 64) {
      min = Math.min(...this.cuantiasMinimas.data['Total'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c));
    }

    if (this.form.Edad < 60) {
      min = Math.min(
        ...this.cuantiasMinimas.data['TotalDerivada'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c)
      );
    }

    if (this.form.Edad < 55) {
      return Math.max(
        Math.min(this.form.BaseReguladora * 1 * 0.55, max),
        min
      );
    }

    if (this.form.Edad >= 55) {
      return Math.max(
        Math.min(this.form.BaseReguladora * 1 * 0.75, max),
        min
      );
    }

    return undefined;
  }

  get importeIncapacidadAbsoluta() {
    if (!(this.cuantiasMaximas && this.cuantiasMaximas.data && this.cuantiasMinimas && this.cuantiasMinimas.data)) {
      return undefined;
    }

    let max = this.cuantiasMaximas.data[0].Cuantia__c;
    let min = Math.min(
      ...this.cuantiasMinimas.data['Absoluta'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c)
    );
    
    return Math.max(Math.min(this.form.BaseReguladora * 1, max), min);
  }  

  get importeGranInvalidez() {
    if (!(this.cuantiasMaximas && this.cuantiasMaximas.data && this.cuantiasMinimas && this.cuantiasMinimas.data)) {
      return undefined;
    }

    let min = Math.min(
      ...this.cuantiasMinimas.data['GranInvalidez'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c)
    );

    return Math.max(1.45 * this.form.BaseReguladora * 1, min);
  }

  get importeIncapacidadParcial() {    
    return this.form.BaseReguladora * 24;
  }

  get edadJubilacionOrdinaria() {
    if (this.form.AnyosCotizados) {
      return this.form.AnyosCotizados >= 38 ? 65 : 67;
    }
    return null;
  }
}