import { LightningElement, api, wire } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import getMinDate from '@salesforce/apex/CalculatorInterviewService.getDaysFromToday';
import saveLaborSituationDetail from '@salesforce/apex/CipSituacionActualController.createLaborSituationDetail';

export default class CipSituacionActual extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview = {};
  isExpiredDate = true;
  laborSituation  = {};

  renderedCallback() {
    switch (this.interview.SituacionLaboral__c) {
        case '01':
          if (!this.template.querySelector("input[value='bajaMedica']").checked) {
            this.template.querySelector("input[value='bajaMedica']").checked = true;
          }
          break;
        case '02':
          if (!this.template.querySelector("input[value='trabajando']").checked) {
            this.template.querySelector("input[value='trabajando']").checked = true;
          }
          break;
        case '03':
          if (!this.template.querySelector("input[value='paro']").checked) {
            this.template.querySelector("input[value='paro']").checked = true;
          }
          break;

        default:
          break;
      }
  }

  saveLaborSituationDetail(){
    this.laborSituation.Contingencia = this.interview.Contingencia__c;
    this.laborSituation.FechaBajaMedica = new Date(this.interview.FechaBajaMedica__c);
    this.laborSituation.FechaParo = new Date(this.interview.Fecha_Paro__c);
    let date = new Date(this.interview.FechaBajaMedica__c);
    date.setDate(date.getDate() + 545);
    this.laborSituation.ProbablyDate = date;
    this.laborSituation.Active = true;
    this.laborSituation.Interview = this.interview.Id;

    saveLaborSituationDetail({
      laborSituationDTO: this.laborSituation
    })
      .then((result) => {
       console.log(result);
      })
      .catch((error) => {
        console.error('Error al guardar los detalles laborales:', error);
      });
  }

  get preventNext() {
    return !(
        this.interview.SituacionLaboral__c &&
        (
          (
            this.interview.SituacionLaboral__c === '01' &&
            this.interview.FechaBajaMedica__c &&
            this.minFechaBajaMedica &&
            this.minFechaBajaMedica.data &&
            new Date(this.interview.FechaBajaMedica__c) >= new Date(this.minFechaBajaMedica.data) &&
          new Date(this.interview.FechaBajaMedica__c) <= new Date()) ||
          this.interview.SituacionLaboral__c !== '01')
      );
  }

  get showFechaBajaMedica() {
    return this.interview.SituacionLaboral__c === '01';
  }

  get showFechaParo() {
    return this.interview.SituacionLaboral__c === '03';
  }

  get startDate() {
    return this.interview.FechaNotificacionResolucion__c || this.interview.FechaIpReconocida__c || new Date(0);
  }

  get maxFechaBajaMedica() {
    return new Date().toISOString().split('T')[0];
  }

  @wire(getMinDate, { days: -730 })
  minFechaBajaMedica;

  handleSelection(event) {
    var option = event.currentTarget.value;
    this.laborSituation.Type = option;
    var _interview = JSON.parse(JSON.stringify(this.interview));

    switch (option) {
      case 'bajaMedica':
        _interview.SituacionLaboral__c = '01';
        break;
      case 'trabajando':
        _interview.SituacionLaboral__c = '02';
        break;
      case 'paro':
        _interview.SituacionLaboral__c = '03';
        break;
      default:
        break;
    }

    this.interview = _interview;
  }

  handleClick(event) {
    var button = event.currentTarget.name;
    var _interview = JSON.parse(JSON.stringify(this.interview));

    switch (button) {
      case 'next':
        this.saveLaborSituationDetail();
        this.action = 'next';
        this.startProgress = 60;
        this.endProgress = 70;
        break;
      case 'back':
        if (_interview.BuyerPersona__c === '01' && _interview.FechaIpReducida__c) {
          _interview.BuyerPersona__c = '03';
        }

        this.interview = _interview;
        this.action = 'back';
        this.startProgress = 60;
        this.endProgress = 50;
        break;
      default:
        break;
    }

    this.dispatchEvent(new FlowNavigationNextEvent());
  }

  handleChange(event) {
    var _interview = JSON.parse(JSON.stringify(this.interview));
    var fieldName = event.currentTarget.dataset.name;
    var value = event.currentTarget.value ? event.currentTarget.value.trim() : null;

    switch (fieldName) {
      case 'fechaBajaMedica':
        _interview.FechaBajaMedica__c = value;
        break;
      default:
        break;
    }

    this.interview = _interview;
  }

  handleChangeParo(event) {
    var _interview = JSON.parse(JSON.stringify(this.interview));
    var fieldName = event.currentTarget.dataset.name;
    var value = event.currentTarget.value ? event.currentTarget.value.trim() : null;

    switch (fieldName) {
      case 'fechaParo':
        _interview.Fecha_Paro__c = value;
        break;
      default:
        break;
    }

    this.interview = _interview;
  }
}