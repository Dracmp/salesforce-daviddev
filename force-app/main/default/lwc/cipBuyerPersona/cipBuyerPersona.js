import { LightningElement, api, wire } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import getDaysMinDate from '@salesforce/apex/CalculatorInterviewService.getDaysFromToday';
import updateBuyerPersonaInfo from '@salesforce/apex/CalculatorInterviewService.updateBuyerPersonaInfo';

export default class CipBuyerPersona extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview;

  showConsulta = false;

  renderedCallback() {
    switch (this.interview.BuyerPersona__c) {
      case '01':
        if (!this.template.querySelector("input[value='solicitarIncapacidad']").checked) {
          this.template.querySelector("input[value='solicitarIncapacidad']").checked = true;
        }
        break;
      case '08':
        if (!this.template.querySelector("input[value='solicitudDenegada']").checked) {
          this.template.querySelector("input[value='solicitudDenegada']").checked = true;
        }
        break;
      case '11':
        if (!this.template.querySelector("input[value='accidente']").checked) {
          this.template.querySelector("input[value='accidente']").checked = true;
        }
        break;
      case '03':
        if (
          !this.template.querySelector("input[value='gradoSuperior']").checked &&
          this.interview.FechaIpReconocida__c
        ) {
          this.template.querySelector("input[value='gradoSuperior']").checked = true;
        }
        break;
      case '09':
        if (!this.template.querySelector("input[value='gradoSuperior']").checked) {
          this.template.querySelector("input[value='gradoSuperior']").checked = true;
        }
        break;
      case '04':
        if (
          !this.template.querySelector("input[value='reduccionPension']").checked &&
          this.interview.FechaIpReconocida__c
        ) {
          this.template.querySelector("input[value='gradoSuperior']").checked = true;
        }
        break;
      case '99':
        if (!this.template.querySelector("input[value='otro']").checked) {
          this.template.querySelector("input[value='otro']").checked = true;
        }
        break;

      default:
        break;
    }
  }

  get preventNext() {
    return (
      !this.interview.BuyerPersona__c ||
      (this.interview.BuyerPersona__c === '99' && !this.interview.BuyerPersonaTextOtro__c) ||
      (this.interview.BuyerPersona__c === '08' && !this.interview.FechaIpDenegada__c) ||
      (this.interview.BuyerPersona__c === '03' && !this.interview.FechaIpReconocida__c) ||
      (this.interview.BuyerPersona__c === '04' && !this.interview.FechaIpReducida__c)
    );
  }

  get isCarolina() {
    return this.interview.BuyerPersona__c === '08';
  }

  get isPabloMontse() {
    return (
      this.interview.BuyerPersona__c === '03' ||
      this.interview.BuyerPersona__c === '09' ||
      this.interview.FechaIpReconocida__c
    );
  }

  get isManuel() {
    return this.interview.BuyerPersona__c === '04';
  }

  get isBuyerPersonaOtros() {
    return this.interview.BuyerPersona__c === '99';
  }

  get today() {
    var d = new Date();
    return d.toISOString().split('T')[0];
  }

  get charCount() {
    var input = this.template.querySelector("lightning-input[data-name=textOtros]");
    if (input) {
      return input.value.length + '/' + input.maxLength;
    }
    return null;
  }

  @wire(getDaysMinDate, { days: -30 })
  minFechaIpDenegada;

  @wire(getDaysMinDate, { days: -60 })
  minFechaIpReconocida;

  handleChange(event) {
    var _interview = JSON.parse(JSON.stringify(this.interview));
    var fieldName = event.currentTarget.dataset.name;
    var value =
      event.currentTarget.value && event.currentTarget.value.trim().length > 0
        ? event.currentTarget.value.trim()
        : null;

    switch (fieldName) {
      case 'textOtros':
        _interview.BuyerPersonaTextOtro__c = value;
        break;
      case 'fechaIPDenegada':
        _interview.FechaIpDenegada__c = value;
        break;
      case 'FechaIPReconocida':
        _interview.FechaIpReconocida__c = value;
        break;
      case 'FechaIPReducida':
        _interview.FechaIpReducida__c = value;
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
        if (
          _interview.FechaIpDenegada__c &&
          new Date(_interview.FechaIpDenegada__c) <= new Date(this.minFechaIpDenegada.data) &&
          _interview.BuyerPersona__c === '08'
        ) {
          _interview.BuyerPersona__c = '01';
        }
        if (
          _interview.FechaIpReconocida__c &&
          new Date(_interview.FechaIpReconocida__c) > new Date(this.minFechaIpReconocida.data) &&
          _interview.BuyerPersona__c === '03'
        ) {
          _interview.BuyerPersona__c = '09';
        }
        if (
          _interview.FechaIpReconocida__c &&
          new Date(_interview.FechaIpReconocida__c) <= new Date(this.minFechaIpReconocida.data) &&
          _interview.BuyerPersona__c === '09'
        ) {
          _interview.BuyerPersona__c = '03';
        }
        switch (_interview.BuyerPersona__c) {
          case '01':
            if (
              _interview.FechaIpDenegada__c &&
              new Date(_interview.FechaIpDenegada__c) >= new Date(this.minFechaIpDenegada.data)
            ) {
              _interview.FechaIpReconocida__c = null;
              _interview.FechaIpDenegada__c = null;
              _interview.FechaIpReducida__c = null;
              _interview.BuyerPersonaTextOtro__c = null;
            } else {
              _interview.FechaIpReconocida__c = null;
              _interview.FechaIpReducida__c = null;
              _interview.BuyerPersonaTextOtro__c = null;
            }
            break;
          case '08':
            _interview.FechaIpReconocida__c = null;
            _interview.FechaIpReducida__c = null;
            _interview.BuyerPersonaTextOtro__c = null;
            break;
          case '03':
            if (
              _interview.FechaIpReconocida__c &&
              new Date(_interview.FechaIpReconocida__c) < new Date(this.minFechaIpReconocida.data)
            ) {
              _interview.FechaIpDenegada__c = null;
              _interview.FechaIpReducida__c = null;
              _interview.BuyerPersonaTextOtro__c = null;
            }
            break;
          case '09':
            if (
              _interview.FechaIpReconocida__c &&
              new Date(_interview.FechaIpReconocida__c) >= new Date(this.minFechaIpReconocida.data)
            ) {
              _interview.FechaIpDenegada__c = null;
              _interview.FechaIpReducida__c = null;
              _interview.BuyerPersonaTextOtro__c = null;
            }
            break;
          case '04':
            _interview.FechaIpReconocida__c = null;
            _interview.FechaIpDenegada__c = null;
            _interview.BuyerPersonaTextOtro__c = null;
            break;
          case '11':
            _interview.FechaIpReconocida__c = null;
            _interview.FechaIpDenegada__c = null;
            _interview.FechaIpReducida__c = null;
            _interview.BuyerPersonaTextOtro__c = null;
            break;
          case '99':
            _interview.FechaIpDenegada__c = null;
            _interview.FechaIpReducida__c = null;
            _interview.FechaIpReconocida__c = null;
            break;
          default:
            break;
        }

        this.interview = _interview;
        if (_interview.BuyerPersona__c === '99') {
          this.showConsulta = true;
          return;
        }

        // Flujo normal para los demás casos
        this.action = 'next';
        this.startProgress = 20;
        this.endProgress = 30;
        break;
      case 'back':
        this.action = 'back';
        this.startProgress = 20;
        this.endProgress = 10;
        break;
      default:
        break;
    }

    this.dispatchEvent(new FlowNavigationNextEvent());
  }

  handleProgramarConsulta() {
    updateBuyerPersonaInfo({ ci: JSON.stringify(this.interview) }).then(() => {
    }).catch(error => { console.error(error); }); 
    window.location.href = "https://calendly.com/abogados-campmany/cp/?";
  }

  handleSelection(event) {
    var option = event.currentTarget.value;
    var _interview = JSON.parse(JSON.stringify(this.interview));

    switch (option) {
      case 'solicitarIncapacidad':
        _interview.BuyerPersona__c = '01';
        break;
      case 'solicitudDenegada':
        _interview.BuyerPersona__c = '08';
        break;
      case 'gradoSuperior':
        _interview.BuyerPersona__c = '03';
        break;
      case 'reduccionPension':
        _interview.BuyerPersona__c = '04';
        break;
      case 'accidente':
        _interview.BuyerPersona__c = '11';
        break;
      case 'otro':
        _interview.BuyerPersona__c = '99';
        break;
      default:
        break;
    }

    this.interview = _interview;
  }
}