import { LightningElement, api, wire } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import getDaysMinDate from '@salesforce/apex/CalculatorInterviewService.getDaysFromToday';
import findCuantiasMax from '@salesforce/apex/CalculatorInterviewService.getCuantiasMax';
import findCuantiasMin from '@salesforce/apex/CalculatorInterviewService.getCuantiasMin';

export default class CipIngresosSalariosManuel extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview = {};

  @wire(findCuantiasMax)
  cuantiasMaximas;
  @wire(findCuantiasMin)
  cuantiasMinimas;
  @wire(getDaysMinDate, { days: -60 })
  minFechaIpReducida;


  get importeIncapacidadTotal() {
    // Verificar que las wires han cargado y que existen las claves requeridas
    if (
      !this.cuantiasMaximas || !this.cuantiasMaximas.data ||
      !this.cuantiasMinimas || !this.cuantiasMinimas.data
    ) {
      return undefined;
    }

    // Extraer el máximo (convertido a número)
    const max = Number(this.cuantiasMaximas.data[0].Cuantia__c) || 0;
    let min = 0;
    const edad = Number(this.interview.Edad__c) || 0;

    // Comprobar existencia de las claves en cuantiasMinimas.data
    if (edad > 64 && this.cuantiasMinimas.data['Absoluta'] && this.cuantiasMinimas.data['Absoluta'].length > 0) {
      min = Math.min(...this.cuantiasMinimas.data['Absoluta'].map(item => Number(item.CuantiaMensual__c) || 0));
    } else if (edad >= 60 && edad <= 64 && this.cuantiasMinimas.data['Total'] && this.cuantiasMinimas.data['Total'].length > 0) {
      min = Math.min(...this.cuantiasMinimas.data['Total'].map(item => Number(item.CuantiaMensual__c) || 0));
    } else if (edad < 60 && this.cuantiasMinimas.data['TotalDerivada'] && this.cuantiasMinimas.data['TotalDerivada'].length > 0) {
      min = Math.min(...this.cuantiasMinimas.data['TotalDerivada'].map(item => Number(item.CuantiaMensual__c) || 0));
    }

    const ultimoSalario = Number(this.interview.UltimoSalarioBaseAccidente__c) || 0;
    const porcentaje = Number(this.interview.PorcentajeAplicable__c) || 0;
    let computed = 0;
    if (edad < 55) {
      computed = ultimoSalario * porcentaje * 0.55;
    } else {
      computed = ultimoSalario * porcentaje * 0.75;
    }
    // Se limita el valor entre el mínimo y el máximo
    computed = Math.min(computed, max);
    computed = Math.max(computed, min);
    return computed;
  }

  get importeIncapacidadAbsoluta() {
    if (
      !this.cuantiasMaximas || !this.cuantiasMaximas.data ||
      !this.cuantiasMinimas || !this.cuantiasMinimas.data
    ) {
      return undefined;
    }
    const max = Number(this.cuantiasMaximas.data[0].Cuantia__c) || 0;
    let min = 0;
    if (this.cuantiasMinimas.data['Absoluta'] && this.cuantiasMinimas.data['Absoluta'].length > 0) {
      min = Math.min(...this.cuantiasMinimas.data['Absoluta'].map(item => Number(item.CuantiaMensual__c) || 0));
    }
    const computed = Number(this.interview.UltimoSalarioBaseAccidente__c) * Number(this.interview.PorcentajeAplicable__c) || 0;
    return Math.max(Math.min(computed, max), min);
  }

  get importeGranInvalidez() {
    if (
      !this.cuantiasMaximas || !this.cuantiasMaximas.data ||
      !this.cuantiasMinimas || !this.cuantiasMinimas.data
    ) {
      return undefined;
    }
    let min = 0;
    if (this.cuantiasMinimas.data['GranInvalidez'] && this.cuantiasMinimas.data['GranInvalidez'].length > 0) {
      min = Math.min(...this.cuantiasMinimas.data['GranInvalidez'].map(item => Number(item.CuantiaMensual__c) || 0));
    }
    const baseReguladora = Number(this.interview.BaseReguladora__c) || 0;
    const porcentaje = Number(this.interview.PorcentajeAplicable__c) || 0;
    const computed = 1.45 * baseReguladora * porcentaje;
    return Math.max(computed, min);
  }

  renderedCallback() {
    var disabilityDegreeQuestions = this.template.querySelectorAll("div[data-name='disabilityDegreeQuestions']");
    switch (this.interview.TieneIpReconocida__c) {
      case '1':
        if (
          this.template.querySelector("input[value='yesDisabilityDegree']") &&
          !this.template.querySelector("input[value='yesDisabilityDegree']").checked
        ) {
          this.template.querySelector("input[value='yesDisabilityDegree']").checked = true;
        }

        if (this.isManuel) {
          disabilityDegreeQuestions[0].classList.remove('slds-hide');
          disabilityDegreeQuestions[1].classList.add('slds-hide');
        }

        break;
      case '0':
        if (
          this.template.querySelector("input[value='noDisabilityDegree']") &&
          !this.template.querySelector("input[value='noDisabilityDegree']").checked
        ) {
          this.template.querySelector("input[value='noDisabilityDegree']").checked = true;
        }

        if (this.isManuel) {
          disabilityDegreeQuestions[0].classList.add('slds-hide');
          disabilityDegreeQuestions[1].classList.remove('slds-hide');
        }

        break;

      default:
        break;
    }
    if (this.interview.TieneIpReconocida__c === '1') {
      switch (this.interview.GradoIpReconocido__c) {
        case '01':
          if (
            this.template.querySelector("input[value='totalReconocidoManuel']") &&
            !this.template.querySelector("input[value='totalReconocidoManuel']").checked
          ) {
            this.template.querySelector("input[value='totalReconocidoManuel']").checked = true;
          }
          break;
        case '02':
          if (
            this.template.querySelector("input[value='totalCualificadaReconocidoManuel']") &&
            !this.template.querySelector("input[value='totalCualificadaReconocidoManuel']").checked
          ) {
            this.template.querySelector("input[value='totalCualificadaReconocidoManuel']").checked = true;
          }
          break;
        case '03':
          if (
            this.template.querySelector("input[value='absolutaReconocidoManuel']") &&
            !this.template.querySelector("input[value='absolutaReconocidoManuel']").checked
          ) {
            this.template.querySelector("input[value='absolutaReconocidoManuel']").checked = true;
          }
          break;
        case '04':
          if (
            this.template.querySelector("input[value='granInvalidezReconocidoManuel']") &&
            !this.template.querySelector("input[value='granInvalidezReconocidoManuel']").checked
          ) {
            this.template.querySelector("input[value='granInvalidezReconocidoManuel']").checked = true;
          }
          break;

        default:
          break;
      }
    }
    if (this.interview.TieneIpReconocida__c === '0') {
      switch (this.interview.GradoIpAnterior__c) {
        case '01':
          if (
            this.template.querySelector("input[value='lastTotalManuel']") &&
            !this.template.querySelector("input[value='lastTotalManuel']").checked
          ) {
            this.template.querySelector("input[value='lastTotalManuel']").checked = true;
          }
          break;
        case '02':
          if (
            this.template.querySelector("input[value='lastTotalCualificadaManuel']") &&
            !this.template.querySelector("input[value='lastTotalCualificadaManuel']").checked
          ) {
            this.template.querySelector("input[value='lastTotalCualificadaManuel']").checked = true;
          }
          break;
        case '03':
          if (
            this.template.querySelector("input[value='lastAbsolutaManuel']") &&
            !this.template.querySelector("input[value='lastAbsolutaManuel']").checked
          ) {
            this.template.querySelector("input[value='lastAbsolutaManuel']").checked = true;
          }
          break;
        case '04':
          if (
            this.template.querySelector("input[value='lastGranInvalidezManuel']") &&
            !this.template.querySelector("input[value='lastGranInvalidezManuel']").checked
          ) {
            this.template.querySelector("input[value='lastGranInvalidezManuel']").checked = true;
          }
          break;

        default:
          break;
      }
    }
  }

  get preventNext() {
    if (
      this.interview.FechaIpReducida__c &&
      new Date(this.interview.FechaIpReducida__c) > new Date(this.minFechaIpReducida.data)
    ) {
      return !(
        (
          this.interview.TieneIpReconocida__c === '1' &&
          this.interview.GradoIpReconocido__c &&
          this.interview.ImportePensionReconocido__c
        ) ||
        (
          this.interview.TieneIpReconocida__c === '0' &&
          this.interview.GradoIpAnterior__c &&
          this.interview.ImportePensionAnterior__c
        )
      );
    }
    return this.interview.TieneIpReconocida__c !== '0' && this.interview.TieneIpReconocida__c !== '1';
  }

  get isManuel() {
    return (
      this.interview.FechaIpReducida__c &&
      new Date(this.interview.FechaIpReducida__c) > new Date(this.minFechaIpReducida.data) &&
      this.interview.BuyerPersona__c === '04'
    );
  }

  get isPablo() {
    return (
      this.interview.FechaIpReducida__c &&
      new Date(this.interview.FechaIpReducida__c) <= new Date(this.minFechaIpReducida.data) &&
      this.interview.TieneIpReconocida__c === '1'
    );
  }

  get isAntonio() {
    return (
      this.interview.FechaIpReducida__c &&
      new Date(this.interview.FechaIpReducida__c) <= new Date(this.minFechaIpReducida.data) &&
      this.interview.TieneIpReconocida__c === '0'
    );
  }

  @wire(getDaysMinDate, { days: -60 })
  minFechaIpReducida;

  handleChange(event) {
    var _interview = JSON.parse(JSON.stringify(this.interview));
    var fieldName = event.currentTarget.dataset.name;
    var value = event.currentTarget.value ? event.currentTarget.value.trim() : null;

    switch (fieldName) {
      case 'currentPensionAmount':
        _interview.ImportePensionReconocido__c = Number(value);
        break;
      case 'lastPensionAmount':
        _interview.ImportePensionAnterior__c = Number(value);
        break;

      default:
        break;
    }

    this.interview = _interview;
  }

  handleClick(event) {
    this.action = event.currentTarget.name;
    var _interview = JSON.parse(JSON.stringify(this.interview));

    switch (this.action) {
      case 'next':
        _interview.UltimoSalarioBaseAccidente__c = null;
        _interview.MejorSalarioSeguido__c = null;
        _interview.SalarioBrutoUtimoAnyo__c = null;
        _interview.SalarioBrutoUltimosAnyos__c = null;

        if (this.isPablo) {
          _interview.BuyerPersona__c = '03';
          _interview.GradoIpReconocido__c = null;
          _interview.ImportePensionReconocido__c = null;
          _interview.GradoIpAnterior__c = null;
          _interview.ImportePensionAnterior__c = null;
        }

        if (this.isAntonio) {
          _interview.BuyerPersona__c = '01';
          _interview.GradoIpReconocido__c = null;
          _interview.ImportePensionReconocido__c = null;
          _interview.GradoIpAnterior__c = null;
          _interview.ImportePensionAnterior__c = null;
        }

        var divisor = 1;

        switch (_interview.GradoIpReconocido__c || _interview.GradoIpAnterior__c) {
          case '01':
            divisor = 0.55;
            break;
          case '02':
            divisor = 0.75;
            break;
          case '03':
            divisor = 1;
            break;
          case '04':
            divisor = 1.45;
            break;

          default:
            break;
        }

        _interview.BaseReguladora__c = _interview.ImportePensionReconocido__c || _interview.ImportePensionAnterior__c / divisor;
        _interview.PorcentajeAplicable__c = 1;

        this.interview = _interview;
        this.interview.ResultadoIpt__c = this.importeIncapacidadTotal;
        this.interview.ResultadoIpa__c = this.importeIncapacidadAbsoluta;
        this.interview.ResultadoGi__c = this.importeGranInvalidez;
        this.dispatchEvent(new FlowNavigationNextEvent());

        break;
      case 'back':
        this.startProgress = 50;
        this.endProgress = 40;
        this.dispatchEvent(new FlowNavigationNextEvent());
        break;
      default:
        break;
    }
  }

  handleSelection(event) {
    var option = event.currentTarget.value;
    var disabilityDegreeQuestions = this.template.querySelectorAll("div[data-name='disabilityDegreeQuestions']");
    var _interview = JSON.parse(JSON.stringify(this.interview));

    switch (option) {
      case 'yesDisabilityDegree':
        _interview.ImportePensionAnterior__c = null;
        _interview.GradoIpAnterior__c = null;
        _interview.TieneIpReconocida__c = '1';
        _interview.GradoIpReconocido__c = null;
        if (disabilityDegreeQuestions.length) {
          disabilityDegreeQuestions[0].classList.remove('slds-hide');
          disabilityDegreeQuestions[1].classList.add('slds-hide');
        }
        break;
      case 'noDisabilityDegree':
        _interview.GradoIpReconocido__c = null;
        _interview.ImportePensionReconocido__c = null;
        _interview.TieneIpReconocida__c = '0';
        if (disabilityDegreeQuestions.length) {
          disabilityDegreeQuestions[0].classList.add('slds-hide');
          disabilityDegreeQuestions[1].classList.remove('slds-hide');
        }
        break;
      case 'totalReconocidoManuel':
        _interview.GradoIpReconocido__c = '01';
        break;
      case 'totalCualificadaReconocidoManuel':
        _interview.GradoIpReconocido__c = '02';
        break;
      case 'absolutaReconocidoManuel':
        _interview.GradoIpReconocido__c = '03';
        break;
      case 'granInvalidezReconocidoManuel':
        _interview.GradoIpReconocido__c = '04';
        break;
      case 'lastTotalManuel':
        _interview.GradoIpAnterior__c = '01';
        break;
      case 'lastTotalCualificadaManuel':
        _interview.GradoIpAnterior__c = '02';
        break;
      case 'lastAbsolutaManuel':
        _interview.GradoIpAnterior__c = '03';
        break;
      case 'lastGranInvalidezManuel':
        _interview.GradoIpAnterior__c = '04';
        break;
      default:
        break;
    }

    this.interview = _interview;
  }
}