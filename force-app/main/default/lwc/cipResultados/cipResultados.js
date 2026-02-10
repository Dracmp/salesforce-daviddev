import { LightningElement, api, wire } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import checkPhone from '@salesforce/apex/CalculatorInterviewService.validatePhone';
import findPlazo from '@salesforce/apex/CalculatorInterviewService.getPlazo';
import properCase from '@salesforce/apex/StringService.properCase';
import saveInterview from '@salesforce/apex/CalculatorInterviewService.updateInterview';
import createValoration from '@salesforce/apex/CipResultadosController.createValorationFromCalculatorInterview';
import getValorationUrl from '@salesforce/apex/CipResultadosController.getValorationUrl';
import findPhone from '@salesforce/apex/CipResultadosController.findDuplicatePhone';
import createAccount from '@salesforce/apex/CalculatorInterviewService.createAccountFromInterview';
import createOpportunity from '@salesforce/apex/CalculatorInterviewService.createOpportunityFromInterview';
import updateAccount from '@salesforce/apex/CipResultadosController.updateAccountFromInterview';
import createLaborSituation from '@salesforce/apex/CipResultadosController.createLaborSituationDetail';

export default class CipResultados extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview;
  buttonLabel = 'Iniciar valoración';
  buttonLabelValoration = 'Ir a mi valoración';
  phoneValid = false;
  isLoadingSpinner = false;
  showDuplicateValoration = false;
  showYesIsChecked = false;
  isBeforeYes = true;
  showWrongPhone = false;
  foundPhone = false;
  valorationUrl;
  error;

  @wire(properCase, { input: '$interview.Nombre__c' })
  customerName;

  connectedCallback() {
    this.initializePlazo();
    let resultadoIpt = this.fixNumber(Number(this.interview.ResultadoIpt__c));
    let resultadoIpa = this.fixNumber(Number(this.interview.ResultadoIpa__c));
    let resultadoGI = this.fixNumber(Number(this.interview.ResultadoGi__c));
    let baseReguladora = this.fixNumber(Number(this.interview.BaseReguladora__c));
    let baseReguladoraAplicable = this.fixNumber(Number(this.interview.BaseReguladoraAplicable__c));
    
    this.interview = { ...this.interview, ResultadoIpt__c: resultadoIpt, ResultadoIpa__c: resultadoIpa, ResultadoGi__c: resultadoGI, BaseReguladora__c: baseReguladora, BaseReguladoraAplicable__c: baseReguladoraAplicable };
  }

  get preventNext() {
    return !(
      this.showCustomerSection ||
      this.interview.ValoracionAsesor__c === false ||
      (this.interview.ValoracionAsesor__c && this.interview.Telefono__c && this.interview.Explicacion__c)
    );
  }

  get isCarolinaMontseManuel() {
    return (
      this.interview.BuyerPersona__c === '08' ||
      this.interview.BuyerPersona__c === '09' ||
      this.interview.BuyerPersona__c === '04'
    );
  }

  get carenciaGenerica() {
    if (this.interview.Edad__c) {
      const age = this.interview.Edad__c;
      if (age <= 30) return (age - 16) / 3;
      if (age <= 40) return 5;
      if (age < 70) return (age - 20) / 4;
    }
    return 0;
  }

  get carenciaEspecifica() {
    if (this.interview.Edad__c) {
      const age = this.interview.Edad__c;
      return age > 30 ? (age - 20) / 4 / 5 : 0;
    }
    return 0;
  }

  get isOlderThan67() {
    return this.interview.Edad__c > 67;
  }

  get charCount() {
    const input = this.template.querySelector('lightning-textarea[data-name=explication]');
    return input && input.value ? `${input.value.length}/${input.maxLength}` : null;
  }

  /* ================== MÉTODOS AUXILIARES ================== */

  initializePlazo() {
    this.isLoadingSpinner = true;
    if (
      this.interview.FechaIpDenegada__c ||
      this.interview.FechaIpReconocida__c ||
      this.interview.FechaIpReducida__c
    ) {
      const startDate =
        this.interview.FechaIpDenegada__c ||
        this.interview.FechaIpReconocida__c ||
        this.interview.FechaIpReducida__c;
      findPlazo({ startDate, province: this.interview.Provincia__c })
        .then(plazo => {
          this.interview = { ...this.interview, Plazo__c: plazo };
          this.isLoadingSpinner = false;
        })
        .catch(error => {
          console.error(error);
          this.isLoadingSpinner = false;
        });
    } else {
      this.isLoadingSpinner = false;
    }
  }

  fixNumber(originalValue) {
    let cadena = originalValue.toFixed(2).replace('.', '');

    if (cadena.length > 6) {
      cadena = cadena.substring(0, 6);
      return Number(cadena.slice(0, 4) + '.' + cadena.slice(4));
    } else {
      return Number(originalValue.toFixed(2));
    }
  }

  handleChange(event) {
    const fieldName = event.currentTarget.dataset.name;
    const value = event.currentTarget.value ? event.currentTarget.value.trim() : null;
    const updatedInterview = { ...this.interview };

    if (fieldName === 'phone') {
      updatedInterview.Telefono__c = value;
      this.clearPhoneError();
    } else if (fieldName === 'explication') {
      updatedInterview.Explicacion__c = value;
    }
    this.interview = updatedInterview;
  }

  handleSelection(event) {
    const option = event.currentTarget.dataset.name;
    const updatedInterview = { ...this.interview };

    if (option === 'yes') {
      updatedInterview.ValoracionAsesor__c = true;
      this.buttonLabel = 'Ir a la valoración';
      this.showYesIsChecked = true;
      this.isBeforeYes = false;
    }
    this.interview = updatedInterview;
  }


  showPhoneError() {
    this.isLoadingSpinner = false;
    this.showWrongPhone = true;
  }

  clearPhoneError() {
    this.showWrongPhone = false;
  }


  updateGTMData(eventName, step) {
    document.dispatchEvent(new CustomEvent('updateGTMdataLayer', { detail: { event: eventName, step } }));
    document.dispatchEvent(new CustomEvent('updateGTMdataLayer', { detail: { event: `${eventName}_${step}` } }));
  }

  /* ================== FLUJO PRINCIPAL ================== */
  async handleClick(event) {
    this.isLoadingSpinner = true;
    this.action = event.currentTarget.name;

    if (this.action !== 'next') {
      this.isLoadingSpinner = false;
      return;
    }

    if (this.interview.ValoracionAsesor__c) {
      this.updateGTMData('calculadora', 'valorar');
    }

    this.startProgress = 90;
    this.endProgress = 100;

    try {
      const result = await checkPhone({ phone: this.interview.Telefono__c });
      if (!result.valid) {
        this.showPhoneError();
      } else {
        this.phoneValid = true;
        this.clearPhoneError();
      }


      const duplicateResult = await findPhone({ phone: this.interview.Telefono__c });
      const duplicateStatus = await this.processDuplicatePhone(duplicateResult);

      if (duplicateStatus.state === 'VALORACION_FOUND' || duplicateStatus.state === 'EXISTING_CLIENT') {
        await updateAccount({ interview: this.interview, phone: this.foundPhone});  
      }

      if (duplicateStatus.state === 'VALORACION_FOUND') {
        this.isLoadingSpinner = false;
        return;
      }
    } catch (error) {
      console.error(error);
      this.isLoadingSpinner = false;
      return;
    }

    if (this.interview.CumpleRequisitosJuridicos__c) {
      if (this.interview.ValoracionAsesor__c && this.phoneValid) {
        await this.processValorationFlow();
      }
    } else {
      this.isLoadingSpinner = false;
      window.open('https://www.campmanyabogados.com/premium', '_blank');
    }
  }

  async processDuplicatePhone(duplicateResult) {
    let state;
    if (duplicateResult.found) {
      this.foundPhone = true;
      if (duplicateResult.valorationId) {
        this.showDuplicateValoration = true;
        this.valorationId = duplicateResult.valorationId;
        state = 'VALORACION_FOUND';
      } else if (duplicateResult.accountId) {
        this.interview.AccountId__c = duplicateResult.accountId;
        state = 'EXISTING_CLIENT';
      }
    } else {
      if (!this.interview.AccountId__c) {
        this.isNewClient = true;
        state = 'NEW_CLIENT';
      } else {
        state = 'EXISTING_CLIENT';
      }
    }
    return { state };
  }

  async processValorationFlow() {
    try {
      if(this.interview.SituacionLaboral__c == '' || this.interview.SituacionLaboral__c == null){
        this.interview.SituacionLaboral__c = '04';
        await createLaborSituation({ ci: this.interview });
      } 

      let accountId;
      if (this.isNewClient) {
        accountId = await this.createAccount();
      }
      const opportunityId = await this.createOpportunity();

      let updatedInterview = {
        ...this.interview,
        Plazo__c: this.interview.Plazo__c,
        ValoracionAsesor__c: this.interview.ValoracionAsesor__c,
        AccountId__c: accountId || this.interview.AccountId__c,
        OpportunityId__c: opportunityId,
        ...(this.phoneValid && { Telefono__c: this.interview.Telefono__c })
      };

      await saveInterview({ ci: updatedInterview });
      await this.createValoracion();
    } catch (error) {
      this.isLoadingSpinner = false;
      console.error('Error en el proceso de valoración: ', error);
      throw error;
    }
  }

  async createAccount() {
    try {
      const result = await createAccount({ interview: this.interview });
      if (result) {
        this.interview.AccountId__c = result.Id;
        return result.Id;
      }
    } catch (error) {
      console.error('Error al crear el Account:', error);
      this.isLoadingSpinner = false;
      this.error = error;
      throw error;
    }
  }

  async createOpportunity() {
    try {
      const result = await createOpportunity({ interview: this.interview });
      if (result) {
        this.interview.OpportunityId__c = result.Id;
        return result.Id;
      }
    } catch (error) {
      console.error('Error al crear la Oportunidad:', error);
      this.isLoadingSpinner = false;
      this.error = error;
      throw error;
    }
  }



  async createValoracion() {
    try {
      this.isLoadingSpinner = true;
      const createResult = await createValoration({ ci: this.interview });
      if (createResult.success) {
        const urlResult = await getValorationUrl({ valorationId: createResult.valorationId });
        if (urlResult.success) {
          const baseUrl = urlResult.url;
          this.isLoadingSpinner = false;
          this.valorationUrl = `${baseUrl}${createResult.valorationId}`;
          window.location.href = this.valorationUrl;
        } else {
          console.error('Error al obtener la URL base:', urlResult.error);
          this.error = urlResult.error;
        }
      } else {
        console.error('Error al crear valoración:', createResult.error);
        this.error = createResult.error;
      }
      this.isLoadingSpinner = false;
    } catch (error) {
      console.error('Error en createValoracion:', error);
      this.error = error;
    }
  }

  handleClickValorationRepeted() {
    getValorationUrl({ valorationId: this.valorationId })
      .then((urlResult) => {
        if (urlResult.success) {
          if (urlResult.status === '_Iniciada') {
            this.valorationUrl = urlResult.url;
          } else {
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