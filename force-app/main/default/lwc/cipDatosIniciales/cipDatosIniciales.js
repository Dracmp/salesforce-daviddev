import { LightningElement, api, wire } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import findProvinces from '@salesforce/apex/CalculatorInterviewService.getProvincias';

export default class CipDatosIniciales extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview;
  provinces = [];
  currentUrl = '';

  connectedCallback() {
    this.currentUrl = window.location.href;
  }

  connectedCallback() {
      this.currentUrl = window.location.href;
  }

  
  get age() {
    if (this.interview.FechaNacimiento__c) {
      var today = new Date();
      var age = today.getFullYear() - new Date(this.interview.FechaNacimiento__c).getFullYear();
      var m = today.getMonth() - new Date(this.interview.FechaNacimiento__c).getMonth();
      if (m < 0 || (m === 0 && today.getDate() < new Date(this.interview.FechaNacimiento__c).getDate())) {
        age--;
      }
      return age;
    }
    return undefined;
  }

  get showAge() {
    return this.age >= 0;
  }

  get maxBirthdate() {
    var d = new Date();
    d.setFullYear(d.getFullYear() - 16);
    return d.toISOString().split('T')[0];
  }

  get preventNext() {
    return !(
      this.interview.FechaNacimiento__c &&
      this.interview.Provincia__c &&
      new Date(this.interview.FechaNacimiento__c) <= new Date(this.maxBirthdate)
    );
  }

  @wire(findProvinces)
  wiredProvinces({ error, data }) {
    if (data) {
      var _provinces = [];
      Object.entries(data).forEach(([key, value]) => {
        _provinces.push({ label: value, value: key });
      });

      _provinces.sort((a, b) => {
        const nameA = a.label.toUpperCase();
        const nameB = b.label.toUpperCase();
        if (nameA < nameB) {
          return -1;
        }
        if (nameA > nameB) {
          return 1;
        }
        return 0;
      });

      this.provinces = _provinces;
    } else if (error) {
      this.provinces = [];
      console.error(error);
    }
  }

  handleChange(event) {
    var _interview = JSON.parse(JSON.stringify(this.interview));
    var fieldName = event.currentTarget.dataset.name;
    var value = event.currentTarget.value ? event.currentTarget.value.trim() : null;

    switch (fieldName) {
      case 'birthdate':
        _interview.FechaNacimiento__c = value;
        break;
      case 'province':
        _interview.Provincia__c = value;
        break;
      default:
        break;
    }

    this.interview = _interview;
  }

  handleClick(event) {
    this.action = event.currentTarget.name;

    switch (this.action) {
      case 'next':
        this.interview.Source_Url__c = this.currentUrl;
        /*
        window.dataLayer = window.dataLayer || [];
        window.dataLayer.push({
          event: 'calculadora',
          step: 'provincia'
        });
        */

        document.dispatchEvent(
          new CustomEvent('updateGTMdataLayer', { detail: { event: 'calculadora', step: 'provincia' } })
        );

        var _interview = JSON.parse(JSON.stringify(this.interview));
        _interview.Edad__c = this.age;
        this.startProgress = 10;
        this.endProgress = 20;
        break;
      case 'back':
        this.startProgress = 10;
        this.endProgress = 0;
        break;
      default:
        break;
    }

    this.interview = _interview;
    this.dispatchEvent(new FlowNavigationNextEvent());
  }
}