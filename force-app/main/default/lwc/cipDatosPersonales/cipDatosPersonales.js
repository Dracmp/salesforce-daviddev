import { LightningElement, api, wire } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import checkEmail from '@salesforce/apex/CalculatorInterviewService.validateEmail';
import duplicateEmail from '@salesforce/apex/CipDatosPersonalesController.findDuplicateEmail';
import getValorationUrl from '@salesforce/apex/CipResultadosController.getValorationUrl';

export default class CipDatosPersonales extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview;

  showDuplicateValoration = false;
  valorationUrl;
  valorationId;

  get preventNext() {
    return !(this.interview.Nombre__c && this.interview.Apellidos__c && this.interview.Email__c);
  }

  handleChange(event) {
    var _interview = JSON.parse(JSON.stringify(this.interview));
    var fieldName = event.currentTarget.dataset.name;
    var value = event.currentTarget.value ? event.currentTarget.value.trim() : null;

    switch (fieldName) {
      case 'firstName':
        _interview.Nombre__c = value;
        break;
      case 'lastName':
        _interview.Apellidos__c = value;
        break;
      case 'email':
        _interview.Email__c = value;
        this.template.querySelector("div[data-name='wrongEmail'").classList.add('slds-hide');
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

        document.dispatchEvent(
          new CustomEvent('updateGTMdataLayer', { detail: { event: 'calculadora', step: 'resultado' } })
        );

        document.dispatchEvent(
          new CustomEvent('updateGTMdataLayer', { detail: { event: 'calculadora_resultado' } })
        );


        var _interview = JSON.parse(JSON.stringify(this.interview));

        if (_interview.BaseReguladora__c >= 0 && _interview.PorcentajeAplicable__c >= 0) {
          _interview.BaseReguladoraAplicable__c = _interview.BaseReguladora__c * _interview.PorcentajeAplicable__c;
        }

        _interview.CumpleRequisitosJuridicos__c =
          _interview.BuyerPersona__c === '04' ||
          _interview.BuyerPersona__c === '03' ||
          _interview.BuyerPersona__c === '09' ||
          (
            (
              (
                (_interview.AnyosCotizados__c || 0) >= this.carenciaGenerica(_interview.Edad__c) &&
                (_interview.AnyosCotizadosUltimosDiez__c || 0) >= this.carenciaEspecifica(_interview.Edad__c)
              ) ||
              _interview.Contingencia__c !== '03'
            ) &&
            _interview.Edad__c <= 67
          );

        this.interview = _interview;

        checkEmail({ email: this.interview.Email__c })
          .then((result) => {
            if (result.valid) {
              duplicateEmail({ email: this.interview.Email__c })
                .then((duplicateResult) => {
                  if (duplicateResult.found) {
                    if (duplicateResult.valorationId) {
                      this.showDuplicateValoration = true;
                      this.valorationId = duplicateResult.valorationId;
                      return;
                    }
                    else if (duplicateResult.accountId){
                      this.interview.AccountId__c = duplicateResult.accountId;
                      this.dispatchEvent(new FlowNavigationNextEvent());
                    }
                  
                  } else {
                    this.dispatchEvent(new FlowNavigationNextEvent());
                  }
                })
                .catch((error) => {
                  console.error('Error en duplicateEmail: ', error);
                });
            } else {
              const errorDiv = this.template.querySelector("div[data-name='wrongEmail']");
              if (errorDiv) {
                errorDiv.classList.remove('slds-hide');
              }
            }
          })
          .catch((error) => {
            console.error('Error en checkEmail: ', error);
          });

        break;
      case 'back':
        var _interview = JSON.parse(JSON.stringify(this.interview));
        _interview.Email__c = null;
        this.interview = _interview;

        let email = this.template.querySelector("lightning-input[data-name='email']");

        if (email.validity.valid) {
          if (
            !this.interview.CumpleRequisitosJuridicos__c ||
            (
              this.interview.RegimenCotizado__c === '05' &&
              (this.interview.BuyerPersona__c === '01' ||
                this.interview.BuyerPersona__c === '08' ||
                this.interview.BuyerPersona__c === '11' ||
                this.interview.BuyerPersona__c === '99')
            )
          ) {
            this.startProgress = 70;
            this.endProgress = 40;
          } else {
            this.startProgress = 70;
            this.endProgress = 60;
          }
          this.dispatchEvent(new FlowNavigationNextEvent());
        }
        break;
      default:
        break;
    }
  }

  carenciaGenerica(age) {
    if (age <= 30) {
      return (age - 16) / 3;
    }

    if (age <= 40) {
      return 5;
    }

    if (age < 70) {
      return (age - 20) / 4;
    }

    return 0;
  }

  carenciaEspecifica(age) {
    return age > 30 ? (age - 20) / 4 / 5 : 0;
  }

  redirectToValoration() {
    getValorationUrl({valorationId: this.valorationId})
      .then((urlResult) => {
        if (urlResult.success) {
          if(urlResult.status === '_Iniciada'){
            this.valorationUrl = urlResult.url;
          }else{
            this.valorationUrl = `${urlResult.url}${this.valorationId}`;
          }
          window.location.href = this.valorationUrl;
        }
      })
      .catch((error) => {
        console.error('Error al llamar a getValorationUrl:', error);
      });
  }
}