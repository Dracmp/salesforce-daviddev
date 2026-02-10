import { LightningElement, api } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';

export default class CipRegimenCotizado extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview;

  get preventNext() {
    return !(this.interview.Profesion__c && this.interview.RegimenCotizado__c);
  }

  get isAntonioCarolinaMauricioOtro() {
    return (
      this.interview.BuyerPersona__c === '01' ||
      this.interview.BuyerPersona__c === '08' ||
      this.interview.BuyerPersona__c === '11' ||
      this.interview.BuyerPersona__c === '99'
    );
  }

  get isPabloMontseManuel() {
    return (
      this.interview.BuyerPersona__c === '03' ||
      this.interview.BuyerPersona__c === '09' ||
      this.interview.BuyerPersona__c === '04'
    );
  }

  get charCount() {
    var input = this.template.querySelector("lightning-input[data-name=profession]");
    if (input) {
      return input.value.length + '/' + input.maxLength;
    }
    return null;
  }

  renderedCallback() {
    switch (this.interview.RegimenCotizado__c) {
      case '01':
        if (!this.template.querySelector("input[value='regimenGeneral']").checked) {
          this.template.querySelector("input[value='regimenGeneral']").checked = true;
        }
        break;
      case '02':
        if (!this.template.querySelector("input[value='retaAutonomo']").checked) {
          this.template.querySelector("input[value='retaAutonomo']").checked = true;
        }
        break;
      case '03':
        if (!this.template.querySelector("input[value='trabajadoresHogar']").checked) {
          this.template.querySelector("input[value='trabajadoresHogar']").checked = true;
        }
        break;
      case '04':
        if (!this.template.querySelector("input[value='regimenMar']").checked) {
          this.template.querySelector("input[value='regimenMar']").checked = true;
        }
        break;
      case '05':
        if (!this.template.querySelector("input[value='clasesPasivas']").checked) {
          this.template.querySelector("input[value='clasesPasivas']").checked = true;
        }
        break;

      default:
        break;
    }
  }

  handleClick(event) {
    var _interview = JSON.parse(JSON.stringify(this.interview));
    var button = event.currentTarget.name;

    switch (button) {
      case 'next':
        /*
        window.dataLayer = window.dataLayer || [];
        window.dataLayer.push({
          event: 'calculadora',
          step: 'regimen'
        });

        window.dataLayer = window.dataLayer || [];
        window.dataLayer.push({
          event: 'calculadora_inicio'
        });
        */

        document.dispatchEvent(
          new CustomEvent('updateGTMdataLayer', { detail: { event: 'calculadora', step: 'regimen' } })
        );

        document.dispatchEvent(
          new CustomEvent('updateGTMdataLayer', { detail: { event: 'calculadora_inicio' } })
        );

        this.action = 'next';
        if (
          this.interview.RegimenCotizado__c === '05' &&
          (this.interview.BuyerPersona__c === '01' ||
            this.interview.BuyerPersona__c === '08' ||
            this.interview.BuyerPersona__c === '11' ||
            this.interview.BuyerPersona__c === '99')
        ) {
          this.startProgress = 40;
          this.endProgress = 70;
        } else {
          this.startProgress = 40;
          this.endProgress = 50;
        }
        break;
      case 'back':
        if (
          _interview.BuyerPersona__c === '11' &&
          _interview.Contingencia__c === '01' &&
          _interview.CambioAntonioMauricio__c
        ) {
          _interview.BuyerPersona__c = '01';
          _interview.CambioAntonioMauricio__c = false;
        }

        this.interview = _interview;

        this.action = 'back';
        this.startProgress = 40;
        this.endProgress = 30;
        break;
      default:
        break;
    }

    this.dispatchEvent(new FlowNavigationNextEvent());
  }

  handleSelection(event) {
    var option = event.currentTarget.value;
    var _interview = JSON.parse(JSON.stringify(this.interview));

    switch (option) {
      case 'regimenGeneral':
        _interview.RegimenCotizado__c = '01';
        break;
      case 'retaAutonomo':
        _interview.RegimenCotizado__c = '02';
        break;
      case 'trabajadoresHogar':
        _interview.RegimenCotizado__c = '03';
        break;
      case 'regimenMar':
        _interview.RegimenCotizado__c = '04';
        break;
      case 'clasesPasivas':
        _interview.RegimenCotizado__c = '05';
        break;
      default:
        break;
    }

    this.interview = _interview;
  }

  handleChange(event) {
    var _interview = JSON.parse(JSON.stringify(this.interview));
    var fieldName = event.currentTarget.dataset.name;
    var value =
    event.currentTarget.value && event.currentTarget.value.trim().length > 0
      ? event.currentTarget.value.trim()
      : null;

    switch (fieldName) {
      case 'profession':
        _interview.Profesion__c = value;
        break;
      default:
        break;
    }

    this.interview = _interview;
  }
}