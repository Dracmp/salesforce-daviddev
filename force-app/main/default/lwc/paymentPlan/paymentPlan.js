import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import savePayments from '@salesforce/apex/PedidoPaymentsController.savePayments';
import validateIban from '@salesforce/apex/IbanUtilities.isValid';

const MAX_PAYMENTS = 8;

class Payment {
  constructor(id, amount, date) {
    this.id = id;
    this.amount = amount;
    this.date = date;
  }

  get hasEmptyDate() {
    return !this.date;
  }
}

export default class PaymentPlan extends NavigationMixin(LightningElement) {
  @api recordId;
  paymentCount = '1';
  hasLoaded = false;
  isFormIncomplete = false;
  @track _payments = [];
  @track errors = [];

  @wire(
    getRecord,
    {
      recordId: '$recordId',
      fields: [
        'RevisoPedido__c.PersonAccount__r.AccountId',
        'RevisoPedido__c.Comments__c',
        'RevisoPedido__c.Expediente__c',
        'RevisoPedido__c.Type__c'
      ]
    }
  )
  wiredPedido;

  get paymentOptions() {
    let options = [];

    for (let index = 0; index < MAX_PAYMENTS; index++) {
      options.push({
        label: (index + 1).toString(),
        value: (index + 1).toString()
      });
    }

    return options;
  }

  get payments() {
    return this._payments.filter((p) => {
      return p.id < this.paymentCount;
    });
  }

  get total() {
    return this._payments
      .filter((p) => {
        return p.amount > 0 && p.id < this.paymentCount;
      })
      .reduce((acc, p) => {
        acc = acc + Number(p.amount);
        return acc;
      }, 0);
  }

  get balance() {
    let amount = this.template.querySelector('lightning-input-field[data-name="total"]')?.value || 0;
    let balance = this.total - amount;

    if (balance > 0) {
      return {
        sign: '+',
        balance: Math.abs(balance),
        class: 'slds-p-horizontal_small slds-text-color_success'
      };
    }

    if (balance < 0) {
      return {
        sign: '-',
        balance: Math.abs(balance),
        class: 'slds-p-horizontal_small slds-text-color_error'
      };
    }

    return {
      sign: null,
      balance: 0,
      class: 'slds-p-horizontal_small slds-hidden'
    };
  }

  get preventSubmit() {
    return this.total <= 0 || (this.total > 0 && this.balance.balance > 0) || this.isFormIncomplete;
  }

  get showTableFooter() {
    return this.paymentCount > 1;
  }

  get hasErrors() {
    return this.errors.length;
  }

  generatePayments() {
    let payments = [];
    for (let index = 0; index < MAX_PAYMENTS; index++) {
      payments.push(new Payment(index, 0, null));
    }
    return payments;
  }

  handleLoad(event) {
    if (!this.hasLoaded && this.recordId && event?.detail?.records && Object.keys(event.detail.records).length) {
      let record = event.detail.records[this.recordId];

      let _payments = this.generatePayments();

      if (record.fields.Precio__c.value) {
        _payments[0].amount = record.fields.Precio__c.value;
      }

      this._payments = _payments;
      this.hasLoaded = true;
      this.stopLoading();
      this.checkForm();
    }
  }

  handleSuccess(event) {
    savePayments({ payments: this.createPaymentRecords(event.detail.id) }).then(() => {
      this[NavigationMixin.GenerateUrl]({
        type: 'standard__recordRelationshipPage',
        attributes: {
          recordId: event.detail.id,
          objectApiName: 'RevisoPedido__c',
          relationshipApiName: 'Cobros__r',
          actionName: 'view'
        }
      }).then((url) => {
        this.closeScreen();

        this.dispatchEvent(
          new ShowToastEvent({
            title: 'Cobros creados',
            message: 'Puedes acceder {0}.',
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
    });
  }

  handleChange(event) {
    let field = event.currentTarget;
    let _payments = [...this._payments];

    switch (field.dataset.name) {
      case 'amount': {
        let paymentId = Number(field.dataset.id);
        _payments[paymentId].amount = Number(field.value);

        if (paymentId === 0) {
          let total = this.template.querySelector('lightning-input-field[data-name="total"]').value || 0;
          let remainder = Number(Math.round(total - Number(field.value) + 'e+2') + 'e-2');
          let amount = remainder / Number(this.paymentCount - 1);

          _payments.forEach((p) => {
            if (p.id > 0) {
              p.amount = Number(Math.round(amount + 'e+2') + 'e-2');
            }
          });
        }

        this._payments = _payments;
        break;
      }

      case 'installments': {
        let total = this.template.querySelector('lightning-input-field[data-name="total"]').value || 0;
        let remainder = Number(Math.round((total % field.value) + 'e+2') + 'e-2');
        let amount = (total - remainder) / field.value;

        this._payments.forEach((p) => {
          p.amount = amount;
        });

        this._payments[0].amount = this._payments[0].amount + remainder;
        this.paymentCount = field.value;
        break;
      }

      case 'date': {
        let paymentId = Number(field.dataset.id);
        _payments[paymentId].date = field.value;

        if (paymentId === 0) {
          let start = new Date(field.value);

          _payments.forEach((p) => {
            if (p.id > 0) {
              let date = new Date(start).setMonth(start.getMonth() + p.id);
              p.date = new Date(date).toISOString().split('T')[0];
            }
          });
        }

        this._payments = _payments;
        break;
      }

      case 'toggle': {
        let paymentId = field?.dataset?.id;

        if (field.checked) {
          _payments[paymentId].date = null;
          this._payments = _payments;
        }

        break;
      }

      case 'iban' : {
        this.checkForm();
        break;
      }

      default:
        break;
    }
  }

  handleClick(event) {
    let buttons = this.template.querySelectorAll('.slds-button-group button');

    buttons.forEach((button) => {
      button.classList.remove('slds-button_brand');
      button.classList.add('slds-button_neutral');
    });

    let currentButton = event.currentTarget;
    currentButton.classList.add('slds-button_brand');

    let iban = this.template.querySelector('lightning-input[data-name="iban"]');

    if (currentButton.name === '01') {
      iban.disabled = true;
      iban.value = null;
    } else {
      iban.disabled = false;
    }

    this.checkForm();
  }

  createPaymentRecords(pedidoId) {
    let paymentMethod = this.template.querySelector('.slds-button-group .slds-button_brand').name;
    let iban = this.template.querySelector('lightning-input[data-name="iban"]')?.value;

    let records = this.payments.map((p) => {
      return {
        Pedido__c: pedidoId,
        ScheduledDate__c: p.date,
        PaymentMethod__c: paymentMethod,
        Iban__c: iban,
        PaymentAmount__c: p.amount * 1.21,
        Account__c: this.wiredPedido?.data?.fields?.PersonAccount__r?.value?.fields?.AccountId?.value,
        Status__c: p.hasEmptyDate ? '02' : '01',
        Comments__c: this.wiredPedido?.data?.fields?.Type__c?.value === '02' ? this.wiredPedido?.data?.fields?.Comments__c?.value : null
      };
    });

    return records;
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

    let iban = this.template.querySelector('lightning-input[data-name="iban"]')?.value;

    if (iban) {
      let validation = await validateIban({ iban: iban }).catch((error) => {
        console.error(error);
      });

      if (!validation.isValid) {
        this.errors.push(validation.errorMessage);
      }
    }

    if (this.hasErrors) {
      this.stopLoading();
      return;
    }

    let form = this.template.querySelector('lightning-record-edit-form');
    form.submit(fields);
  }

  closeScreen() {
    this.dispatchEvent(new CloseActionScreenEvent());
  }

  checkForm() {
    let requiredInputs = this.template.querySelectorAll('lightning-input-field:not(.slds-hide), lightning-input[data-name="iban"]');
    this.isFormIncomplete = [...requiredInputs].some((input) => {
      return !input.value && !input.disabled;
    });
  }
}