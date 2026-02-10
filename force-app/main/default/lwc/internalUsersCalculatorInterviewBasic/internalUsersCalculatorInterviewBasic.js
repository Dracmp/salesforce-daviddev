import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import findAge from '@salesforce/apex/InternalUsersCalculatorInterviewService.getAge';

export default class InternalUsersCalculatorInterviewBasic extends NavigationMixin(LightningElement) {
  @api recordId;
  @wire(getRecord, {
    recordId: '$recordId',
    fields: ['Account.PersonBirthdate']
  })
  wiredAccount;

  @wire(findAge, {
    birthdate: '$refs.FechaNacimiento__c.value',
  })
  wiredAge;

  preventSubmit = true;

  get birthdate() {
    return this.wiredAccount.data?.fields?.PersonBirthdate?.value;
  }

  async submitForm() {
    this.errors = [];
    this.startLoading();
    let inputs = this.template.querySelectorAll('lightning-input-field');

    let fields = [...inputs]
      .filter((input) => {
        return !input.disabled;
      })
      .reduce((result, input) => {
        result[input.fieldName] = input.value;
        return result;
      }, {});

    fields.AccountId__c = this.recordId;
    fields.Tipo__c = '01';

    let form = this.template.querySelector('lightning-record-edit-form');

    if (this.hasErrors) {
      this.stopLoading();
      return;
    }

    form.submit(fields);
  }

  startLoading() {
    var spinner = this.template.querySelector('.ca-spinner-container');
    var body = this.template.querySelector('.ca-body-container');
    var footer = this.template.querySelector('.ca-footer-container');

    spinner.classList.remove('slds-hide');
    body.classList.add('slds-hide');
    footer.classList.add('slds-hide');
  }

  stopLoading() {
    var spinner = this.template.querySelector('.ca-spinner-container');
    var body = this.template.querySelector('.ca-body-container');
    var footer = this.template.querySelector('.ca-footer-container');

    spinner.classList.add('slds-hide');
    body.classList.remove('slds-hide');
    footer.classList.remove('slds-hide');
  }

  handleLoad(event) {
    console.log(JSON.stringify(event));
    this.stopLoading();
    this.checkForm();
  }

  handleSuccess(event) {
    this[NavigationMixin.GenerateUrl]({
      type: 'standard__recordPage',
      attributes: {
        recordId: event.detail.id,
        actionName: 'view'
      }
    }).then((url) => {
      this.closeScreen();

      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Cálculo realizado',
          message: 'Puedes acceder {0}!',
          variant: 'success',
          messageData: [
            {
              url,
              label: 'aquí'
            }
          ]
        })
      );
    });
  }

  handleChange() {
    this.checkForm();
  }

  closeScreen() {
    this.dispatchEvent(new CloseActionScreenEvent());
  }

  checkForm() {
    let requiredInputs = this.template.querySelectorAll('lightning-input-field');
    this.preventSubmit = [...requiredInputs].some((input) => {
      return !input.value;
    });
  }
}