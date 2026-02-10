import { LightningElement, api, track, wire } from 'lwc';
import { RefreshEvent } from 'lightning/refresh';
import checkEmail from '@salesforce/apex/ExternalFormService.validateEmail';
import checkPhone from '@salesforce/apex/ExternalFormService.validatePhone';
import findProvinces from '@salesforce/apex/ExternalFormService.getProvinces';
import addWorkingDays from '@salesforce/apex/ExternalFormService.addWorkingDays';
import daysBetween from '@salesforce/apex/ExternalFormService.daysBetween';
import findPlaces from '@salesforce/apex/ExternalFormService.getPresentationPlaces';
import saveAccount from '@salesforce/apex/ExternalFormService.createAccount';
import saveExternalFormLog from '@salesforce/apex/ExternalFormService.createExternalFormLog';
import saveExternalFormSave from '@salesforce/apex/ExternalFormService.createExternalFormSave';
import updateExternalFormLog from '@salesforce/apex/ExternalFormService.updateExternalFormLog';
import saveOpportunity from '@salesforce/apex/ExternalFormService.upsertOpportunity';
import createValoration from '@salesforce/apex/FormDespidoController.createValorationFromDespidoForm';
import findOpportunityOwner from '@salesforce/apex/ExternalFormService.getOpportunityOwner';
import enrollToCadence from '@salesforce/apex/ExternalFormService.enrollToCadence';
import getCadences from '@salesforce/apex/ExternalFormService.getOpportunityCadences';
import getValorationUrl from '@salesforce/apex/CipResultadosController.getValorationUrl';

import checkAccount from '@salesforce/apex/ExternalFormService.checkAccount';
import checkValoration from '@salesforce/apex/ExternalFormService.checkValoration';
import updateOpportunity from '@salesforce/apex/ExternalFormService.updateOpportunityValoration';

export default class FormDespido extends LightningElement {
  currentPage = 1;
  isFormValid = false;
  logId;

  @track personAccount = {};
  @track opportunity = {};
  @track asesor = {};
  @api ipAddress;
  @api sourceUrl;

  valorationDTO = {};

  valorationUrl;
  valorationId;
  showValorationActive = false;

  get provinceOptions() {
    if (this.provinces.data) {
      let _provinces = Object.entries(this.provinces.data).map((entry) => {
        return {
          label: entry[1],
          value: entry[0]
        };
      });

      _provinces.sort(function (a, b) {
        if (a.value === '08') {
          return -1;
        }
        if (b.value === '08') {
          return 1;
        }
        if (a.value === '28') {
          return -1;
        }
        if (b.value === '28') {
          return 1;
        }
        if (a.value === '99') {
          return 1;
        }
        if (b.value === '99') {
          return -1;
        }
        return a.label.localeCompare(b.label, "es", { ignorePunctuation: true });
      });

      return _provinces;
    }

    return [];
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

  get isSixthPage() {
    return this.currentPage === 6;
  }

  get preventNext() {
    switch (this.currentPage) {
      case 1:
        return !(
          this.checkForm() &&
          this.isFormValid &&
          this.opportunity?.DissmisalDate__c &&
          this.opportunity?.HiringDate__c &&
          this.personAccount?.Province__pc &&
          this.opportunity?.SalarioBruto__c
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
        return false;
      case 4:
        return null;
      default:
        return false;
    }
  }

  get presentationPlace() {
    if (this.personAccount?.Province__pc && this.places.data) {
      return this.places.data[this.personAccount.Province__pc];
    }
    return null;
  }

  get hrefCall() {
    return this.asesor?.Phone ? `tel:${this.asesor.Phone}` : null;
  }

  get callOptions() {
    return [
      { label: 'Por la mañana', value: '01' },
      { label: 'Por la tarde', value: '02' },
      { label: 'Indistinto', value: '03' }
    ];
  }

  @wire(findProvinces, {})
  provinces;

  @wire(daysBetween, { startDate: '$opportunity.DissmisalDate__c', endDate: '$opportunity.HiringDate__c' })
  daysInCompany;

  @wire(addWorkingDays, {
    province: '$personAccount.Province__pc',
    startDate: '$opportunity.DissmisalDate__c',
    daysToAdd: 20
  })
  deadline;

  @wire(findPlaces, {})
  places;

  async handleClick(event) {
    let button = event.currentTarget;

    switch (button.name) {
      case 'next':
        switch (this.currentPage) {
          case 1:
            saveExternalFormLog({ record: { Type__c: '02', Ip__c: this.ipAddress, SourceUrl__c: this.sourceUrl } })
              .then((LogId) => {
                this.logId = LogId;
                saveExternalFormSave({
                  record: {
                    Payload__c: JSON.stringify({
                      fecha_despido: this.opportunity.DissmisalDate__c,
                      fecha_contratacion: this.opportunity.HiringDate__c,
                      provincia: this.personAccount.Province__pc,
                      salario_bruto: this.opportunity.SalarioBruto__c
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
              this.stopLoading();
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
            this.valorationId = null;
            this.personAccount.Id = null;

            let accountId = await checkAccount({ record: this.personAccount });

            if (accountId) {
              this.valorationId = await checkValoration({ accountId: accountId, Type: 'Despido' });
            } else {
              accountId = await saveAccount({ record: this.personAccount });
            }

            this.personAccount.Id = accountId;
            this.opportunity.AccountId = accountId;

            updateExternalFormLog({ accountId: accountId, externalFormLogId: this.logId })
              .then(() => { })
              .catch((error) => {
                console.error(error);
              });

            if (this.valorationId) {

              this.showValorationActive = true;
              this.currentPage = 5;
              this.stopLoading();

            } else {

              this.opportunity.Type = 'Despido';
              this.opportunity.BuyerPersona__c = '05';
              this.opportunity.FinePlazo__c = this.deadline.data;
              this.opportunity.CloseDate = this.deadline.data;

              let opportunityId = await saveOpportunity({ record: this.opportunity });
              this.opportunity.Id = opportunityId;

              this.asesor = await findOpportunityOwner({ record: this.opportunity });

              this.valorationDTO.hiringDate = this.opportunity.HiringDate__c;
              this.valorationDTO.dismissalDate = this.opportunity.DissmisalDate__c;
              this.valorationDTO.salary = parseInt(this.opportunity.SalarioBruto__c);
              this.valorationDTO.opportunity = this.opportunity.Id;
              this.valorationDTO.buyerPersona = 'persona_' + this.opportunity.BuyerPersona__c.replace('0', '');
              this.valorationDTO.laboralSituation = 'Paro';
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
                }
              })
              .catch((error) => {
                console.error('Error al llamar a getValorationUrl:', error);
              });

            if (!this.showValorationActive) {
              if (this.daysInCompany?.data <= 730) {
                this.currentPage = 3;
                this.stopLoading();
              } else {
                this.currentPage = 4;
                this.stopLoading();
              }

              window.postMessage({ event: 'formulariopaso2' }, this.sourceUrl);
            }

            break;

          case 4:
            saveExternalFormSave({
              record: {
                Payload__c: JSON.stringify({
                  llamar_ahora: false,
                  horario: this.opportunity.CallPreference__c
                }),
                ExternalFormLog__c: this.logId
              }
            })
              .then(() => { })
              .catch((error) => {
                console.error(error);
              });

            await saveOpportunity({ record: this.opportunity });

            this.currentPage = 5;
            window.dataLayer = window.dataLayer || [];

            // Envia el evento a HubSpot
            window.postMessage({ event: 'postformularioprefieroquemellamen' }, this.sourceUrl);
            console.log('Mensaje de postMessage para postformularioprefieroquemellamen enviado.');
            break;

          default:
        }
        break;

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

        this.currentPage = 6;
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

  handleChange(event) {
    let inputDataset = event.currentTarget.dataset;

    if (Object.hasOwn(inputDataset, 'opportunityFieldName')) {
      this.opportunity[inputDataset.opportunityFieldName] = event.currentTarget.value;

      if (inputDataset.opportunityFieldName === 'DissmisalDate__c') {
        let dissmisalDateField = this.template.querySelector('lightning-input[data-opportunity-field-name="DissmisalDate__c"]');
        if (this.opportunity.DissmisalDate__c && new Date(this.opportunity.DissmisalDate__c) > new Date()) {
          dissmisalDateField.setCustomValidity('La fecha no puede ser superior a hoy');
          this.isFormValid = false;
          dissmisalDateField.reportValidity();
        } else {
          if (this.opportunity.DissmisalDate__c && this.personAccount.Province__pc) {
            addWorkingDays({ province: this.personAccount.Province_pc, daysToAdd: -20 })
              .then((result) => {
                if (!result) {
                  return;
                }

                if (new Date(this.opportunity.DissmisalDate__c) < new Date(result)) {
                  dissmisalDateField.setCustomValidity(
                    'El plazo para reclamar el despido ha superado los 20 días hábiles'
                  );
                  this.isFormValid = false;
                  this.refs.copy.classList.remove('slds-hide');
                  this.template.querySelector('lightning-button').classList.add('slds-hide');
                } else {
                  dissmisalDateField.setCustomValidity('');
                  this.isFormValid = true;
                  this.refs.copy.classList.add('slds-hide');
                  this.template.querySelector('lightning-button').classList.remove('slds-hide');
                }
                dissmisalDateField.reportValidity();
              })
              .catch((error) => {
                console.error(error);
              });
          } else {
            dissmisalDateField.setCustomValidity('');
            dissmisalDateField.reportValidity();
            this.isFormValid = true;
            this.refs.copy.classList.add('slds-hide');
          }
        }
      }

      if (
        (
          inputDataset.opportunityFieldName === 'HiringDate__c' ||
          inputDataset.opportunityFieldName === 'DissmisalDate__c'
        ) &&
        this.opportunity.HiringDate__c &&
        this.opportunity.DissmisalDate__c
      ) {
        let hiringDateField = this.template.querySelector('lightning-input[data-opportunity-field-name="HiringDate__c"]');
        if (new Date(this.opportunity.HiringDate__c) > new Date(this.opportunity.DissmisalDate__c)) {
          hiringDateField.setCustomValidity('La fecha de contratación no debe ser superior a la fecha de despido');
          this.isFormValid = false;
        } else {
          hiringDateField.setCustomValidity('');
          this.isFormValid = true;
        }
        hiringDateField.reportValidity();
      }
    }

    if (Object.hasOwn(inputDataset, 'accountFieldName')) {
      this.personAccount[inputDataset.accountFieldName] = event.currentTarget.value;
      let dissmisalDateField = this.template.querySelector(
        'lightning-input[data-opportunity-field-name="DissmisalDate__c"]'
      );

      if (inputDataset.accountFieldName === 'Province__pc') {
        if (this.opportunity.DissmisalDate__c && this.personAccount.Province__pc) {
          addWorkingDays({ province: this.personAccount.Province_pc, daysToAdd: -20 })
            .then((result) => {
              if (!result) {
                return;
              }

              if (new Date(this.opportunity.DissmisalDate__c) < new Date(result)) {
                dissmisalDateField.setCustomValidity(
                  'El plazo para reclamar el despido ha superado los 20 días hábiles'
                );
                this.isFormValid = false;
                this.refs.copy.classList.remove('slds-hide');
                this.template.querySelector('lightning-button').classList.add('slds-hide');
              } else {
                dissmisalDateField.setCustomValidity('');
                this.isFormValid = true;
                this.refs.copy.classList.add('slds-hide');
                this.template.querySelector('lightning-button').classList.remove('slds-hide');
              }
              dissmisalDateField.reportValidity();
            })
            .catch((error) => {
              console.error(error);
            });
        } else {
          this.refs.copy.classList.add('slds-hide');
        }
      }
    }

    this.dispatchEvent(new RefreshEvent());
  }

  async resetForm() {

    this.opportunity.DissmisalDate__c = null;
    this.opportunity.HiringDate__c = null;
    this.personAccount.Province__pc = null;
    this.opportunity.SalarioBruto__c = null;
    this.personAccount.FirstName = null;
    this.personAccount.LastName = null;
    this.personAccount.PersonEmail = null;
    this.personAccount.Phone = null;

  }

  checkForm() {
    let inputs = this.template.querySelectorAll('lightning-input');

    return [...inputs].every((i) => {
      return i.checkValidity();
    });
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