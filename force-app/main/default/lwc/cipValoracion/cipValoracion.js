import { LightningElement, api, wire } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import findCuantiasMax from '@salesforce/apex/CalculatorInterviewService.getCuantiasMax';
import findCuantiasMin from '@salesforce/apex/CalculatorInterviewService.getCuantiasMin';
import findAsesor from '@salesforce/apex/CalculatorInterviewService.getAsesor';

export default class CipValoracion extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview;

  @wire(findCuantiasMax)
  cuantiasMaximas;

  @wire(findCuantiasMin)
  cuantiasMinimas;

  @wire(findAsesor, { interviewId: '$interview.Id' })
  asesor;

  get isCarolinaMontseManuel() {
    return (
      this.interview.BuyerPersona__c === '08' ||
      this.interview.BuyerPersona__c === '09' ||
      this.interview.BuyerPersona__c === '04'
    );
  }

  get isAntonioMauricio() {
    return this.interview.BuyerPersona__c === '01' || this.interview.BuyerPersona__c === '11';
  }

  get isCarolina() {
    return this.interview.BuyerPersona__c === '08';
  }

  get isPabloMontse() {
    return this.interview.BuyerPersona__c === '03' || this.interview.BuyerPersona__c === '09';
  }

  get isMontse() {
    return this.interview.BuyerPersona__c === '09';
  }

  get isManuel() {
    return this.interview.BuyerPersona__c === '04';
  }

  get isOtro() {
    return this.interview.BuyerPersona__c === '99';
  }

  get isClasesPasivasAntonioCarolinaMauricioOtros() {
    return (
      this.interview.RegimenCotizado__c === '05' &&
      (this.interview.BuyerPersona__c === '01' ||
        this.interview.BuyerPersona__c === '08' ||
        this.interview.BuyerPersona__c === '11' ||
        this.interview.BuyerPersona__c === '99')
    );
  }

  get showVolver() {
    return !(this.isClasesPasivasAntonioCarolinaMauricioOtros || this.interview.ValoracionAsesor__c);
  }

  get importeIncapacidadTotal() {
    return this.interview.ResultadoIpt__c;
  }

  get importeIncapacidadAbsoluta() {
    return this.interview.ResultadoIpa__c;
  }

  get importeGranInvalidez() {
    return this.interview.ResultadoGi__c;
  }

  get showTableIncapacidadTotal() {
    if (!this.importeIncapacidadTotal || this.interview.Edad__c > 64 || this.interview.Edad__c < 60) {
      return false;
    }

    return (
      this.importeIncapacidadTotal ===
      Math.min(...this.cuantiasMinimas.data['Total'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c))
    );
  }

  get showTableIncapacidadAbsoluta() {
    return (
      this.importeIncapacidadAbsoluta &&
      this.importeIncapacidadAbsoluta ===
        Math.min(...this.cuantiasMinimas.data['Absoluta'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c))
    );
  }

  get showTableGranInvalidez() {
    return (
      this.importeGranInvalidez &&
      this.importeGranInvalidez ===
        Math.min(...this.cuantiasMinimas.data['GranInvalidez'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c))
    );
  }

  get showTableIncapacidadTotalMayor65() {
    if (!this.importeIncapacidadTotal || this.interview.Edad__c <= 64) {
      return false;
    }

    return (
      this.importeIncapacidadTotal ===
      Math.min(...this.cuantiasMinimas.data['Absoluta'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c))
    );
  }

  get showTableIncapacidadTotalDerivada() {
    if (!this.importeIncapacidadTotal || this.interview.Edad__c >= 60) {
      return false;
    }

    return (
      this.importeIncapacidadTotal ===
      Math.min(...this.cuantiasMinimas.data['TotalDerivada'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c))
    );
  }

  get incapacidadTotalExcedida() {
    return this.importeIncapacidadTotal
      ? this.importeIncapacidadTotal === this.cuantiasMaximas.data[0].Cuantia__c
      : false;
  }

  get incapacidadAbsolutaExcedida() {
    return this.importeIncapacidadAbsoluta
      ? this.importeIncapacidadAbsoluta === this.cuantiasMaximas.data[0].Cuantia__c
      : false;
  }

  get incapacidadGranInvalidezExcedida() {
    //return this.importeGranInvalidez ? this.importeGranInvalidez === 4586.01 : false;
    return false;
  }

  get topeMaximoAplicado() {
    return this.incapacidadTotalExcedida || this.incapacidadAbsolutaExcedida || this.incapacidadGranInvalidezExcedida;
  }

  get topeMinimoIncapacidadTotal() {
    return (
      this.showTableIncapacidadTotal || this.showTableIncapacidadTotalMayor65 || this.showTableIncapacidadTotalDerivada
    );
  }

  get topeMinimoAplicado() {
    return this.topeMinimoIncapacidadTotal || this.showTableIncapacidadAbsoluta || this.showTableGranInvalidez;
  }

  get asesorTitle() {
    if (this.asesor.data && this.asesor.data.Title) {
      return this.asesor.data.Title.toLowerCase();
    }
    return null;
  }

  get percentByAge() {
    return this.interview.Edad__c < 55 ? '55%' : '75%';
  }

  handleClick(event) {
    this.action = event.currentTarget.name;

    switch (this.action) {
      case 'next':
        this.startProgress = 100;
        this.endProgress = 100;
        window.open('https://www.campmanyabogados.com/premium', '_blank');
        break;
      case 'back':
        this.dispatchEvent(new FlowNavigationNextEvent());
        this.startProgress = 100;
        this.endProgress = 90;
        break;
      default:
        break;
    }
  }
}