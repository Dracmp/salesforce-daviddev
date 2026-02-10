import { LightningElement, api, track, wire } from 'lwc';
import findProducts from '@salesforce/apex/StripeApiService.getProductsWithPrices';
import findProvinces from '@salesforce/apex/ExternalFormService.getProvinces';
import createSession from '@salesforce/apex/StripeApiService.getCheckoutSession';
import saveAccount from '@salesforce/apex/ExternalFormService.createAccount';
import checkEmail from '@salesforce/apex/ExternalFormService.validateEmail';
import checkPhone from '@salesforce/apex/ExternalFormService.validatePhone';
import checkDuplicate from '@salesforce/apex/ExternalFormService.isDuplicateUser';
import saveExternalFormLog from '@salesforce/apex/ExternalFormService.createExternalFormLog';
import saveExternalFormSave from '@salesforce/apex/ExternalFormService.createExternalFormSave';
import updateExternalFormLog from '@salesforce/apex/ExternalFormService.updateExternalFormLog';
import saveOpportunity from '@salesforce/apex/ExternalFormService.upsertOpportunity';
import saveLines from '@salesforce/apex/ExternalFormService.insertOpportunityPremiumProducts';

class StripeProduct {
  constructor(obj) {
    Object.assign(this, obj);

    if (this.prices) {
      this.prices.forEach((price) => {
        price._amount = price.unit_amount / 100;
      });
      this.prices.sort((a, b) => {
        if (Number(a.metadata.order) < Number(b.metadata.order)) {
          return -1;
        }
        if (Number(a.metadata.order) > Number(b.metadata.order)) {
          return 1;
        }
        return 0;
      });
    }
  }
}

export default class FormSignUpPremium extends LightningElement {
  @track personAccount = {};
  products = [];
  priceId;
  logId;
  @api ipAddress;
  @api sourceUrl;

  @wire(findProducts, {})
  wiredProducts({ error, data }) {
    if (data) {
      this.products = data
        .map((product) => {
          return new StripeProduct(JSON.parse(JSON.stringify(product)));
        })
        .sort((a, b) => {
          if (Number(a.metadata.order) < Number(b.metadata.order)) {
            return -1;
          }
          if (Number(a.metadata.order) > Number(b.metadata.order)) {
            return 1;
          }
          return 0;
        });
    }

    if (error) {
      console.error(error);
    }
  }

  @wire(findProvinces, {})
  provinces;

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

  get preventNext() {
    return (
      !this.checkForm() ||
      !this.personAccount?.FirstName ||
      !this.personAccount?.LastName ||
      !this.personAccount?.PersonEmail ||
      !this.personAccount?.Province__pc ||
      !this.personAccount?.Phone ||
      !this.priceId
    );
  }

  async handleClick(event) {
    console.log(event.currentTarget);
    let target = event.currentTarget;

    switch (target.nodeName) {
      case 'INPUT':
        this.priceId = target.dataset.stripeId;
        break;

      case 'LIGHTNING-BUTTON':
        await this.validateFields();

        if (!this.checkForm()) {
          return;
        }

        this.startLoading();

        checkDuplicate({ email: this.personAccount.PersonEmail })
          .then(async (result) => {
            let emailField = this.template.querySelector('lightning-input[data-field-name="PersonEmail"]');
            if (result) {
              emailField.setCustomValidity('Ya existe un usuario con este correo.');
              this.stopLoading();
            } else {
              emailField.setCustomValidity('');

              try {
                this.logId = await saveExternalFormLog({
                  record: {
                    Type__c: '03',
                    Ip__c: this.ipAddress,
                    SourceUrl__c: this.sourceUrl
                  }
                });

                await saveExternalFormSave({
                  record: {
                    Payload__c: JSON.stringify({
                      nombre: this.personAccount.FirstName,
                      apellidos: this.personAccount.LastName,
                      email: this.personAccount.PersonEmail,
                      provincia: this.personAccount.Province__pc,
                      telefono: this.personAccount.Phone,
                      precio: this.priceId
                    }),
                    ExternalFormLog__c: this.logId
                  }
                });
              } catch (error) {
                console.error('Error');
                this.stopLoading();
                return;
              }

              saveAccount({ record: this.personAccount })
                .then(async (accId) => {
                  this.personAccount.Id = accId;

                  updateExternalFormLog({ accountId: accId, externalFormLogId: this.logId })
                  .then(() => {})
                  .catch((error) => {
                    console.error(error);
                  });

                  let opportunityId = await saveOpportunity({ record: {AccountId : accId} });

                  await saveLines({ opportunityId : opportunityId, priceId : this.priceId });

                  createSession({ a: this.personAccount, priceId: this.priceId, opportunityId: opportunityId })
                    .then((session) => {
                      if (session) {
                        window.location.href = session.url;
                      } else {
                        console.error('Error');
                        this.stopLoading();
                      }
                    })
                    .catch((error) => {
                      console.error(error);
                      this.stopLoading();
                    });
                })
                .catch((error) => {
                  console.error(error);
                  this.stopLoading();
                });
            }
            emailField.reportValidity();
          })
          .catch((error) => {
            console.error(error);
            this.stopLoading();
          });

        break;

      default:
        break;
    }
  }

  handleChange(event) {
    let inputDataset = event.currentTarget.dataset;

    if (Object.hasOwn(inputDataset, 'fieldName')) {
      this.personAccount[inputDataset.fieldName] = event.currentTarget.value;

      if (inputDataset.fieldName === 'PersonEmail' && this.personAccount[inputDataset.fieldName]) {
        this.personAccount.PersonEmail = this.personAccount.PersonEmail.toLowerCase();
      }
    }
  }

  startLoading() {
    this.refs.spinnerContainer.classList.remove('slds-hide');
    this.refs.bodyContainer.classList.add('slds-hide');
  }

  stopLoading() {
    this.refs.spinnerContainer.classList.add('slds-hide');
    this.refs.bodyContainer.classList.remove('slds-hide');
  }

  async validateFields() {
    return Promise.all([
      checkEmail({ email: this.personAccount.PersonEmail }),
      checkPhone({ phone: this.personAccount.Phone })
    ]).then((result) => {
      let emailValidationResult = result[0];
      let phoneValidationResult = result[1];

      let emailField = this.template.querySelector('lightning-input[data-field-name="PersonEmail"]');
      let phoneField = this.template.querySelector('lightning-input[data-field-name="Phone"]');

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
}