import { LightningElement, api, wire } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import findPorcentajeAplicablePorPeriodo from '@salesforce/apex/CalculatorInterviewService.getPorcentajeAplicablePorPeriodo';
import findCuantiasMax from '@salesforce/apex/CalculatorInterviewService.getCuantiasMax';
import findCuantiasMin from '@salesforce/apex/CalculatorInterviewService.getCuantiasMin';

export default class CipIngresosSalariales extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview = {};


  @wire(findCuantiasMax)
  cuantiasMaximas;

  @wire(findCuantiasMin)
  cuantiasMinimas;

  renderedCallback() {
    if (this.isPantallaD) {
      switch (this.interview.GradoIpReconocido__c) {
        case '01':
          if (!this.template.querySelector("input[value='totalReconocidoMontse']").checked) {
            this.template.querySelector("input[value='totalReconocidoMontse']").checked = true;
          }
          break;
        case '02':
          if (!this.template.querySelector("input[value='totalCualificadaReconocidoMontse']").checked) {
            this.template.querySelector("input[value='totalCualificadaReconocidoMontse']").checked = true;
          }
          break;
        case '03':
          if (!this.template.querySelector("input[value='absolutaReconocidoMontse']").checked) {
            this.template.querySelector("input[value='absolutaReconocidoMontse']").checked = true;
          }
          break;
        case '04':
          if (!this.template.querySelector("input[value='granInvalidezReconocidoMontse']").checked) {
            this.template.querySelector("input[value='granInvalidezReconocidoMontse']").checked = true;
          }
          break;

        default:
          break;
      }
    }
  }

  get preventNext() {
    if (this.isPantallaA) {
      return !(this.interview.UltimoSalarioBaseAccidente__c && this.interview.UltimoSalarioBaseAccidente__c > 0);
    }
    if (this.isPantallaB) {
      return !(this.interview.MejorSalarioSeguido__c && this.interview.MejorSalarioSeguido__c > 0);
    }
    if (this.isPantallaC) {
      return !(
        this.showWorkingYearsLastTenYears &&
        this.showSalaryTable &&
        ((this.interview.SalarioBrutoUtimoAnyo__c && this.interview.SalarioBrutoUtimoAnyo__c > 0) ||
          this.interview.SalarioBrutoUltimosAnyos__c)
          && this.interview.SalarioBrutoUtimoAnyo__c > 16539
      );
    }
    if (this.isPantallaD) {
      return !(
        this.interview.ImportePensionReconocido__c &&
        this.interview.ImportePensionReconocido__c > 0 &&
        this.interview.GradoIpReconocido__c
      );
    }
  }

  get importeIncapacidadTotal() {
    if (!(this.cuantiasMaximas && this.cuantiasMaximas.data && this.cuantiasMinimas && this.cuantiasMinimas.data)) {
      return undefined;
    }

    let max = this.cuantiasMaximas.data[0].Cuantia__c;
    let min = 0;

    if (this.interview.Edad__c > 64) {
      min = Math.min(...this.cuantiasMinimas.data['Absoluta'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c));
    }

    if (this.interview.Edad__c >= 60 && this.interview.Edad__c <= 64) {
      min = Math.min(...this.cuantiasMinimas.data['Total'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c));
    }

    if (this.interview.Edad__c < 60) {
      min = Math.min(
        ...this.cuantiasMinimas.data['TotalDerivada'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c)
      );
    }

    if (this.interview.Edad__c < 55) {
      return Math.max(
        Math.min(this.interview.BaseReguladora__c * this.interview.PorcentajeAplicable__c * 0.55, max),
        min
      );
    }

    if (this.interview.Edad__c >= 55) {
      return Math.max(
        Math.min(this.interview.BaseReguladora__c * this.interview.PorcentajeAplicable__c * 0.75, max),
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
    
    return Math.max(Math.min(this.interview.BaseReguladora__c * this.interview.PorcentajeAplicable__c, max), min);
  }

  get importeGranInvalidez() {
    if (!(this.cuantiasMaximas && this.cuantiasMaximas.data && this.cuantiasMinimas && this.cuantiasMinimas.data)) {
      return undefined;
    }

    //let max = 4586.01;
    let min = Math.min(
      ...this.cuantiasMinimas.data['GranInvalidez'].map((limiteIngreso) => limiteIngreso.CuantiaMensual__c)
    );

    return Math.max(1.45 * this.interview.BaseReguladora__c * this.interview.PorcentajeAplicable__c, min);
  }

  get table() {
    if (this.carenciaGenerica) {
      var _table = [];

      for (let i = 0; i < this.carenciaGenerica; i++) {
        _table.push({ year: `Año ${new Date().getFullYear() - i}`, salary: 0 });
      }

      if (this.carenciaGenerica < _table.length) {
        _table[_table.length - 1].year = `${_table[_table.length - 1].year} (últimos ${Math.round(
          (this.carenciaGenerica - Math.floor(this.carenciaGenerica)) * 14
        )} meses)`;
      }

      return this.interview.SalarioBrutoUltimosAnyos__c &&
        JSON.parse(this.interview.SalarioBrutoUltimosAnyos__c).length === this.carenciaGenericaTecho
        ? JSON.parse(this.interview.SalarioBrutoUltimosAnyos__c)
        : _table;
    }

    return [];
  }

  get carenciaGenerica() {
    var edad = this.interview.Edad__c;
    var carenciaGenerica;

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

  get edadJubilacionOrdinaria() {
    if (this.interview.AnyosCotizados__c) {
      return this.interview.AnyosCotizados__c >= 38 ? 65 : 67;
    }
    return null;
  }

  get cotizacionFicticia() {
    if (this.interview.Edad__c && this.edadJubilacionOrdinaria) {
      return (
        (this.interview.AnyosCotizados__c +
          (this.edadJubilacionOrdinaria - Math.min(this.interview.Edad__c, this.edadJubilacionOrdinaria))) *
        12
      );
    }
    return null;
  }

  get isPantallaA() {
    return (
      (this.interview.Contingencia__c === '01' || this.interview.Contingencia__c === '04') &&
      this.interview.RegimenCotizado__c !== '05' &&
      (
        this.interview.BuyerPersona__c === '01' ||
        this.interview.BuyerPersona__c === '08' ||
        this.interview.BuyerPersona__c === '11' ||
        this.interview.BuyerPersona__c === '99'
      )
    );
  }

  get isPantallaB() {
    return (
      this.interview.Contingencia__c === '02' &&
      this.interview.RegimenCotizado__c !== '05' &&
      (
        this.interview.BuyerPersona__c === '01' ||
        this.interview.BuyerPersona__c === '08' ||
        this.interview.BuyerPersona__c === '11' ||
        this.interview.BuyerPersona__c === '99'
      )
    );
  }

  get isPantallaC() {
    return (
      this.interview.Contingencia__c === '03' &&
      this.interview.RegimenCotizado__c !== '05' &&
      (
        this.interview.BuyerPersona__c === '01' ||
        this.interview.BuyerPersona__c === '08' ||
        this.interview.BuyerPersona__c === '11' ||
        this.interview.BuyerPersona__c === '99'
      )
    );
  }

  get isPantallaD() {
    return (
      this.interview.BuyerPersona__c === '03' ||
      this.interview.BuyerPersona__c === '09'
    );
  }

  get isPantallaDA() {
    return this.interview.BuyerPersona__c === '03';
  }

  get isPantallaDB() {
    return this.interview.BuyerPersona__c === '09';
  }

  get maxContributionYears() {
    return (this.interview.Edad__c || 16) - 16;
  }

  get messageWhenRangeOverflowWorkingYears() {
    return 'No puedes cotizar más de ' + this.maxContributionYears + ' años.';
  }

  get maxWorkingYearsLastTenYears() {
    return Math.min(this.interview.AnyosCotizados__c || 0, 10);
  }

  get messageWhenRangeOverflowWorkingYearsLastTenYears() {
    return this.interview.AnyosCotizadosUltimosDiez__c > this.interview.AnyosCotizados__c
      ? 'No puedes cotizar más años en los últimos 10 años que en total.'
      : 'El valor máximo permitido es 10.';
  }

  get showWorkingYearsLastTenYears() {
    return this.interview.AnyosCotizados__c && this.interview.AnyosCotizados__c <= this.maxContributionYears;
  }

  get showSalaryTable() {
    return (
      this.showWorkingYearsLastTenYears &&
      this.interview.AnyosCotizadosUltimosDiez__c <= 10 &&
      this.interview.AnyosCotizadosUltimosDiez__c >= 0 &&
      this.interview.AnyosCotizadosUltimosDiez__c <= this.interview.AnyosCotizados__c
    );
  }

  handleChange(event) {
    var _interview = JSON.parse(JSON.stringify(this.interview));
    var _table = Array.from(this.table);
    var fieldName = event.currentTarget.dataset.name;
    var value = event.currentTarget.value ? event.currentTarget.value.trim() : null;

    switch (fieldName) {
      case 'lastSalaryAccident':
        _interview.UltimoSalarioBaseAccidente__c = Number(value);
        break;
      case 'bestContinuesSalary':
        _interview.MejorSalarioSeguido__c = Number(value);
        break;
      case 'workingYears':
        _interview.AnyosCotizados__c = Number(value);
        break;
      case 'workingYearsLastTenYears':
        _interview.AnyosCotizadosUltimosDiez__c = Number(value);
        break;
      case 'currentPensionAmount':
        _interview.ImportePensionReconocido__c = Number(value);
        break;
      case 'salary':
        var index = event.currentTarget.dataset.index;
        _table[index].salary = Number(value);
        _interview.SalarioBrutoUltimosAnyos__c = JSON.stringify(_table, null, 2);
        break;
      case 'lastYearSalary':
        _interview.SalarioBrutoUtimoAnyo__c = Number(value);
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
        if (this.isPantallaA) {
          _interview.MejorSalarioSeguido__c = null;
          _interview.SalarioBrutoUtimoAnyo__c = null;
          _interview.SalarioBrutoUltimosAnyos__c = null;
          _interview.GradoIpReconocido__c = null;
          _interview.ImportePensionReconocido__c = null;
          _interview.GradoIpAnterior__c = null;
          _interview.ImportePensionAnterior__c = null;

          _interview.BaseReguladora__c = _interview.UltimoSalarioBaseAccidente__c;
          _interview.PorcentajeAplicable__c = 1;

          this.interview = _interview;
          this.interview.ResultadoIpt__c = this.importeIncapacidadTotal;
          this.interview.ResultadoIpa__c = this.importeIncapacidadAbsoluta;
          this.interview.ResultadoGi__c = this.importeGranInvalidez;

          this.dispatchEvent(new FlowNavigationNextEvent());
        }
        if (this.isPantallaB) {
          _interview.UltimoSalarioBaseAccidente__c = null;
          _interview.SalarioBrutoUtimoAnyo__c = null;
          _interview.SalarioBrutoUltimosAnyos__c = null;
          _interview.GradoIpReconocido__c = null;
          _interview.ImportePensionReconocido__c = null;
          _interview.GradoIpAnterior__c = null;
          _interview.ImportePensionAnterior__c = null;

          _interview.BaseReguladora__c = _interview.MejorSalarioSeguido__c / 28;
          _interview.PorcentajeAplicable__c = 1;

          this.interview = _interview;
          this.interview.ResultadoIpt__c = this.importeIncapacidadTotal;
          this.interview.ResultadoIpa__c = this.importeIncapacidadAbsoluta;
          this.interview.ResultadoGi__c = this.importeGranInvalidez;

          this.dispatchEvent(new FlowNavigationNextEvent());
        }
        if (this.isPantallaC) {
          _interview.UltimoSalarioBaseAccidente__c = null;
          _interview.MejorSalarioSeguido__c = null;
          _interview.GradoIpReconocido__c = null;
          _interview.ImportePensionReconocido__c = null;
          _interview.GradoIpAnterior__c = null;
          _interview.ImportePensionAnterior__c = null;

          _interview.BaseReguladora__c = _interview.SalarioBrutoUtimoAnyo__c
            ? _interview.SalarioBrutoUtimoAnyo__c / 14
            : this.table.reduce((accumulator, item) => {
              return accumulator + item.salary;
            }, 0) /
            (this.carenciaGenerica * 14);

          findPorcentajeAplicablePorPeriodo()
            .then((mdts) => {
              _interview.PorcentajeAplicable__c = 0;

              if (this.cotizacionFicticia >= 180) {
                _interview.PorcentajeAplicable__c += mdts[0].PrimerosQuinceAnyos__c;
              }

              var mesesAdicionales = this.cotizacionFicticia - 180;

              mdts[0].MesesAdicionales__r.forEach((ma) => {
                if (mesesAdicionales <= 0) {
                  return;
                }

                _interview.PorcentajeAplicable__c +=
                  Math.min(mesesAdicionales, ma.MesFin__c - ma.MesInicio__c) * ma.Coeficiente__c;
                mesesAdicionales -= ma.MesFin__c;
              });

              _interview.PorcentajeAplicable__c /= 100;

              this.interview = _interview;
              this.interview.ResultadoIpt__c = this.importeIncapacidadTotal;
              this.interview.ResultadoIpa__c = this.importeIncapacidadAbsoluta;
              this.interview.ResultadoGi__c = this.importeGranInvalidez;

              this.dispatchEvent(new FlowNavigationNextEvent());
            })
            .catch((error) => {
              console.error(error);
            });
        }
        if (this.isPantallaD) {
          _interview.UltimoSalarioBaseAccidente__c = null;
          _interview.MejorSalarioSeguido__c = null;
          _interview.SalarioBrutoUtimoAnyo__c = null;
          _interview.SalarioBrutoUltimosAnyos__c = null;
          _interview.GradoIpAnterior__c = null;
          _interview.ImportePensionAnterior__c = null;

          var divisor = 1;

          switch (_interview.GradoIpReconocido__c) {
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

          _interview.BaseReguladora__c = _interview.ImportePensionReconocido__c / divisor;
          _interview.PorcentajeAplicable__c = 1;

          this.interview = _interview;
          this.interview.ResultadoIpt__c = this.importeIncapacidadTotal;
          this.interview.ResultadoIpa__c = this.importeIncapacidadAbsoluta;
          this.interview.ResultadoGi__c = this.importeGranInvalidez;

          this.dispatchEvent(new FlowNavigationNextEvent());
        }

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
    var salary = this.template.querySelectorAll("div[data-name='salary']");
    var _interview = JSON.parse(JSON.stringify(this.interview));

    switch (option) {
      case 'yesSalary':
        _interview.SalarioBrutoUltimosAnyos__c = null;
        salary[0].classList.remove('slds-hide');
        salary[1].classList.add('slds-hide');
        break;
      case 'noSalary':
        _interview.SalarioBrutoUtimoAnyo__c = null;
        salary[0].classList.add('slds-hide');
        salary[1].classList.remove('slds-hide');
        break;
      case 'totalReconocidoMontse':
        _interview.GradoIpReconocido__c = '01';
        break;
      case 'totalCualificadaReconocidoMontse':
        _interview.GradoIpReconocido__c = '02';
        break;
      case 'absolutaReconocidoMontse':
        _interview.GradoIpReconocido__c = '03';
        break;
      default:
        break;
    }

    this.interview = _interview;
  }
}