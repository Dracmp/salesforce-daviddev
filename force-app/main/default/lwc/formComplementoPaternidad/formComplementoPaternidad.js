/* eslint-disable no-case-declarations */
import { LightningElement, api, track } from 'lwc';
import saveAccount from '@salesforce/apex/ExternalFormService.createAccount';
import checkEmail from '@salesforce/apex/ExternalFormService.validateEmail';
import checkPhone from '@salesforce/apex/ExternalFormService.validatePhone';
import updateAccount from '@salesforce/apex/ExternalFormService.updateAccountFields';
import saveExternalFormLog from '@salesforce/apex/ExternalFormService.createExternalFormLog';
import saveExternalFormSave from '@salesforce/apex/ExternalFormService.createExternalFormSave';
import updateExternalFormLog from '@salesforce/apex/ExternalFormService.updateExternalFormLog';
import saveOpportunity from '@salesforce/apex/ExternalFormService.upsertOpportunity';
import findOpportunityOwner from '@salesforce/apex/ExternalFormService.getOpportunityOwner';
import createValoration from '@salesforce/apex/FormComplementoPaternidadController.createValoration';
import getValorationUrl from '@salesforce/apex/CipResultadosController.getValorationUrl';

import checkAccount from '@salesforce/apex/ExternalFormService.checkAccount';
import checkValoration from '@salesforce/apex/ExternalFormService.checkValoration';
import updateOpportunity from '@salesforce/apex/ExternalFormService.updateOpportunityValoration';

export default class FormComplementoPaternidad extends LightningElement {
  currentPage = 1;
  @track personAccount = {};
  @track opportunity = {};
  @track asesor = {};
  logId;
  @api ipAddress;
  @api sourceUrl;
  valorationDTO = {};
  valorationUrl;

  valorationId;
  showValorationActive = false;

  get hrefCall() {
    return this.asesor?.Phone ? `tel:${this.asesor.Phone}` : null;
  }

  get isFirstPage() {
    return this.currentPage === 1;
  }

  get isSecondPage() {
    return this.currentPage === 2;
  }

  get isThirdPage() {
    return this.currentPage === 3;
  }

  get isFourthPage() {
    return this.currentPage === 4;
  }

  get isFifthPage() {
    return this.currentPage === 5;
  }

  get showCuantia() {
    return (
      this.opportunity?.PrestacionPaternidad__c &&
      this.opportunity?.FechaResolucionSentenciaPaternidad__c &&
      this.opportunity?.NumeroHijosComplementoPaternidad__c
    );
  }

  get preventNext() {
    switch (this.currentPage) {
      case 1:
        return !(
          this.checkForm() &&
          this.opportunity?.PrestacionPaternidad__c &&
          this.opportunity?.FechaResolucionSentenciaPaternidad__c &&
          this.opportunity?.NumeroHijosComplementoPaternidad__c &&
          this.opportunity?.ImportePensionReconocido__c
        );
      case 2:
        return !(
          this.checkForm() &&
          this.personAccount?.FirstName &&
          this.personAccount?.LastName &&
          this.personAccount?.PersonEmail &&
          this.personAccount?.Phone
        );
      case 3:
        return !this.opportunity?.CallPreference__c;
      default:
        return false;
    }
  }

  get prestacionOptions() {
    return [
      { label: 'Incapacidad permanente', value: '02' },
      {
        label: 'Jubilación (excepto parcial o anticipada voluntaria)',
        value: '01'
      },
      { label: 'Viudedad', value: '03' }
    ];
  }

  get hijos() {
    return [
      { label: '2', value: '2' },
      { label: '3', value: '3' },
      { label: '4 o más', value: '4 o más' }
    ];
  }

  get callOptions() {
    return [
      { label: 'Por la mañana', value: '01' },
      { label: 'Por la tarde', value: '02' },
      { label: 'Indistinto', value: '03' }
    ];
  }

  handleChange(event) {
    let inputDataset = event.currentTarget.dataset;

    if (Object.hasOwn(inputDataset, 'opportunityFieldName')) {
      this.opportunity[inputDataset.opportunityFieldName] = event.currentTarget.value;
    }

    if (Object.hasOwn(inputDataset, 'accountFieldName')) {
      this.personAccount[inputDataset.accountFieldName] = event.currentTarget.value;
      if (inputDataset.accountFieldName === 'PersonEmail') {
        let emailField = this.template.querySelector('lightning-input[data-account-field-name="PersonEmail"]');
        emailField.setCustomValidity('');
        emailField.reportValidity();
      }
      if (inputDataset.accountFieldName === 'Phone') {
        let phoneField = this.template.querySelector('lightning-input[data-account-field-name="Phone"]');
        phoneField.setCustomValidity('');
        phoneField.reportValidity();
      }
    }
  }

  async handleClick(event) {
    let button = event.currentTarget;

    switch (button.name) {
      case 'next':
        switch (this.currentPage) {
          case 1:
            if (!this.checkForm()) {
              return;
            }

            saveExternalFormLog({ record: { Type__c: '01', Ip__c: this.ipAddress, SourceUrl__c: this.sourceUrl } })
              .then((LogId) => {
                this.logId = LogId;
                saveExternalFormSave({
                  record: {
                    Payload__c: JSON.stringify({
                      tipo_prestacion: this.opportunity.PrestacionPaternidad__c,
                      fecha_paternidad: this.opportunity.FechaResolucionSentenciaPaternidad__c,
                      numero_hijos: this.opportunity.NumeroHijosComplementoPaternidad__c,
                      cuantia: this.opportunity.ImportePensionReconocido__c
                    }),
                    ExternalFormLog__c: LogId
                  }
                })
                  .then(() => { })
                  .catch((error) => {
                    console.error(error);
                  });
              })
              .catch((error) => {
                console.error(error);
              });

            this.showValorationActive = false;
            this.currentPage = 2;
            window.postMessage({ event: 'formulariopaso1' }, this.sourceUrl);
            return;

          case 2:
            this.startLoading();
            await this.validateFields();

            if (!this.checkForm()) {
              return;
            }

            saveExternalFormSave({
              record: {
                Payload__c: JSON.stringify({
                  nombre: this.personAccount.FirstName,
                  apellidos: this.personAccount.LastName,
                  email: this.personAccount.PersonEmail,
                  telefono: this.personAccount.Phone
                }),
                ExternalFormLog__c: this.logId
              }
            })
              .then(() => { })
              .catch((error) => {
                console.error(error);
              });

            //check account
            this.showValorationActive = false;
            this.personAccount.Id = null
            this.valorationId = null;
            
            let accountId = await checkAccount({ record: this.personAccount }); 

            if(accountId){
              this.valorationId = await checkValoration({ accountId: accountId, Type: 'Complemento paternidad'});
            }else{
              accountId = await saveAccount({ record: this.personAccount });
            }

            this.personAccount.Id = accountId;
            this.opportunity.AccountId = accountId;

            updateExternalFormLog({ accountId: accountId, externalFormLogId: this.logId })
              .then(() => { })
              .catch((error) => {
                console.error(error);
              });

            if(this.valorationId){

              this.currentPage = 5;
              this.showValorationActive = true;
              this.stopLoading();

            }else{ 

              this.opportunity.Type = 'Complemento paternidad';
              this.opportunity.BuyerPersona__c = '16';

              let opportunityId = await saveOpportunity({ record: this.opportunity });
              this.opportunity.Id = opportunityId;
              this.asesor = await findOpportunityOwner({ record: this.opportunity });
              this.valorationDTO.children = this.opportunity.NumeroHijosComplementoPaternidad__c;
              this.valorationDTO.opportunity = this.opportunity.Id;
              this.valorationDTO.buyerPersona = 'persona_' + this.opportunity.BuyerPersona__c.replace('0', '');
              this.valorationDTO.name = this.personAccount.FirstName + ' ' + this.personAccount.LastName;

              let resultValoration = await createValoration({ valorationDTO: this.valorationDTO });
              this.valorationId = resultValoration.valorationId;

              updateOpportunity({
                opportunityId: this.opportunity.Id,
                valorationId: this.valorationId,
              });         
            
            }

            getValorationUrl({ valorationId: this.valorationId })
              .then((urlResult) => {
                if (urlResult.success) {
                  if (urlResult.status === '_Iniciada') {
                    this.valorationUrl = urlResult.url;
                  } else {
                    this.valorationUrl = `${urlResult.url}${this.valorationId}`;
                    if(!this.showValorationActive){
                      window.location.href = this.valorationUrl;
                     }
                  } 
                  this.stopLoading();
                }
              })
              .catch((error) => {
                console.error('Error al llamar a getValorationUrl:', error);
              });

            return;
          default:
            return;
        }

      case 'back':
        if (this.isSecondPage) {
          this.currentPage = 1;
        }
        break;

      case 'later':
        this.refs.callOptions.classList.remove('slds-hide');
        this.template.querySelector('lightning-button').classList.remove('slds-hide');
        break;

      case 'now':
        saveExternalFormSave({
          record: {
            Payload__c: JSON.stringify({
              llamar_ahora: true
            }),
            ExternalFormLog__c: this.logId
          }
        })
          .then(() => { })
          .catch((error) => {
            console.error(error);
          });

        updateAccount({
          accountId: this.personAccount.Id,
          cadence: 'JotformComplementoPaternidad',
          callPreference: this.opportunity?.CallPreference__c
        });
        break;
      default:
        break;
    }
  }

  async validateFields() {
    return Promise.all([
      checkEmail({ email: this.personAccount.PersonEmail }),
      checkPhone({ phone: this.personAccount.Phone })
    ]).then((result) => {
      let emailValidationResult = result[0];
      let phoneValidationResult = result[1];

      let emailField = this.template.querySelector('lightning-input[data-account-field-name="PersonEmail"]');
      let phoneField = this.template.querySelector('lightning-input[data-account-field-name="Phone"]');

      if (emailValidationResult.valid) {
        emailField.setCustomValidity('');
      } else {
        emailField.setCustomValidity('Correo electrónico inválido');
      }

      if (phoneValidationResult.valid) {
        phoneField.setCustomValidity('');
      } else {
        phoneField.setCustomValidity('Teléfono inválido');
      }

      emailField.reportValidity();
      phoneField.reportValidity();
    });
  }

  checkForm() {
    let inputs = this.template.querySelectorAll('lightning-combobox, lightning-input');

    return [...inputs].every((i) => {
      return i.checkValidity();
    });
  }

  async resetForm() {

    this.opportunity.PrestacionPaternidad__c = null;
    this.opportunity.FechaResolucionSentenciaPaternidad__c = null;
    this.opportunity.NumeroHijosComplementoPaternidad__c = null;
    this.opportunity.ImportePensionReconocido__c = null;
    this.personAccount.FirstName = null;
    this.personAccount.LastName = null;
    this.personAccount.PersonEmail = null;
    this.personAccount.Phone = null;

  }

  startLoading() {
    this.refs.spinnerContainer.classList.remove('slds-hide');
    this.refs.bodyContainer.classList.add('slds-hide');
  }

  stopLoading() {
    this.refs.spinnerContainer.classList.add('slds-hide');
    this.refs.bodyContainer.classList.remove('slds-hide');
  }

}