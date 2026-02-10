import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from 'lightning/confirm';
import userId from '@salesforce/user/Id';
import validateIban from '@salesforce/apex/IbanUtilities.isValid';
import findDiscounts from '@salesforce/apex/ServiceService.getDiscounts';
import findExpedientes from '@salesforce/apex/ExpedienteService.getOpenCaseRecords';

export default class NewServiceFromOpportunity extends NavigationMixin(LightningElement) {
  @api recordId;
  preventSubmit = true;
  @track errors = [];
  @track discountOptions = [];
  @track opportunity = {};
  @track pricingModelOptions = [];
  showPercentageField = false;
  showPaymentFields = false;
  selectedPricingModel = null;
  selectedInstallments = '1';
  selectedPaymentMethod = '01';
  selectedDiscount = 'Sin descuento';
  selectedSuccessPercentage = null;
  pricingModelInitialized = false;
  currentBuyerPersonaIsDismissal = null;

  @wire(getRecord, {
    recordId: '$recordId',
    fields: [
      'Opportunity.RecordType.DeveloperName',
      'Opportunity.AccountId',
      'Opportunity.BuyerPersona__c',
      'Opportunity.Responsible__c',
      'Opportunity.Account.CampmanyPremiumUser__pc'
    ]
  })
  async wiredOpportunity({ error, data }) {
    if (data) {
      this.opportunity = data;
      let _discountOptions = [];
      let discounts = await findDiscounts();
      let expedientes = await findExpedientes({ accountId: data.fields.AccountId.value });

      for (const [key, value] of Object.entries(discounts)) {
        switch (key) {
          case 'Premium':
            if (data.fields.Account.value.fields.CampmanyPremiumUser__pc.value === 'Active') {
              _discountOptions.push({ value: key, label: value });
            }
            break;
          case '50% segundo expediente':
            if (expedientes.length) {
              _discountOptions.push({ value: key, label: value });
            }
            break;
          default:
            _discountOptions.push({ value: key, label: value });
            break;
        }
      }

      this.discountOptions = _discountOptions;
      const buyerPersona = data.fields.BuyerPersona__c?.value;
      this.setPricingModelOptions(buyerPersona);
    }

    if (error) {
      console.error(error);
    }
  }

  setPricingModelOptions(buyerPersona) {
    const isDismissal = buyerPersona === '05';
    if (this.currentBuyerPersonaIsDismissal !== isDismissal) {
      this.pricingModelInitialized = false;
      this.currentBuyerPersonaIsDismissal = isDismissal;
    }
    const options = isDismissal
      ? [
          { label: 'Porcentaje a Resultado', value: 'Porcentaje a Resultado' },
          { label: 'Tarifa Fija', value: 'Tarifa Fija' }
        ]
      : [{ label: 'Tarifa Fija', value: 'Tarifa Fija' }];

    this.pricingModelOptions = options;

    const defaultModel = isDismissal ? 'Porcentaje a Resultado' : 'Tarifa Fija';
    const hasCurrentOption = options.some((option) => option.value === this.selectedPricingModel);

    if (!this.pricingModelInitialized || !hasCurrentOption) {
      this.handlePricingModelChange({ target: { value: defaultModel } });
      this.pricingModelInitialized = true;
    }
  }

  options = [
    { label: '1', value: '1' },
    { label: '2', value: '2' },
    { label: '3', value: '3' }
  ];

  get defaultType() {
    if (this.opportunity.fields) {
      let buyerPersona = this.opportunity.fields.BuyerPersona__c.value;

      switch (buyerPersona) {
        case '01':
          return 'IP';
        case '02':
          return 'IT - Alta médica';
        case '10':
          return 'Discapacidad';
        case '06':
          return 'Seguro de vida';
        case '05':
          return 'Despido';
        case '99':
          return 'Otros';
        case '16':
          return 'Complemento paternidad';

        default:
          return null;
      }
    }

    return null;
  }

  get hasErrors() {
    return this.errors.length;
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

    const installmentsCombo = this.template.querySelector('lightning-combobox[data-name="installments"]');
    const installmentsValue = installmentsCombo ? installmentsCombo.value : this.selectedInstallments;
    let installments = parseInt(installmentsValue || this.selectedInstallments || '1', 10);

    const paymentButton = this.template.querySelector('.slds-button-group .slds-button_brand');
    const paymentMethod = paymentButton ? paymentButton.name : this.selectedPaymentMethod;

    if (Number.isNaN(installments) || installments <= 0) {
      installments = 1;
    }

    if (paymentMethod === '02' && !fields.Iban__c) {
      //Mostrar alerta
      const result = await LightningConfirm.open({
        message: 'Por favor, si puedes cumplimenta el campo IBAN para facilitar el cobro.',
        variant: 'headerless',
        label: 'this is the aria-label value'
      });

      if (!result) {
        this.stopLoading();
        return;
      }
    }

    const discountCombo = this.template.querySelector('lightning-combobox[data-name="discount"]');
    const discountValue = discountCombo ? discountCombo.value : this.selectedDiscount;
    if (discountValue) {
      fields.Descuento__c = discountValue;
    }
    fields.PaymentMethod__c = paymentMethod;
    fields.Payments__c = this.showPaymentFields ? installments : null;
    fields.Account__c = this.opportunity?.fields?.AccountId?.value;

    const pricingModelCombo = this.template.querySelector('lightning-combobox[data-name="pricingModel"]');
    const pricingModelValue = pricingModelCombo ? pricingModelCombo.value : this.selectedPricingModel;
    if (pricingModelValue) {
      fields.PricingModel__c = pricingModelValue;
    }

    const percentageInput = this.template.querySelector('lightning-input[data-name="successPercentage"]');
    const percentageValue = percentageInput ? percentageInput.value : this.selectedSuccessPercentage;
    if (percentageValue) {
      fields.SuccessPercentage__c = parseFloat(percentageValue) / 100; // Convertir a decimal
    }

    if (!this.showPaymentFields && Object.prototype.hasOwnProperty.call(fields, 'ScheduledDate__c')) {
      delete fields.ScheduledDate__c;
    }

    if (this.showPaymentFields && fields.ScheduledDate__c) {
      let minDate = new Date();
      let maxDate = new Date(new Date(minDate).setMonth(minDate.getMonth() + 1));
      let selectedDate = new Date(fields.ScheduledDate__c);

      if (selectedDate < minDate) {
        this.errors.push('La fecha de pago no puede ser inferior a hoy.');
      }

      if (selectedDate > maxDate) {
        this.errors.push('La fecha de pago no puede ser superior a un mes.');
      }
    }

    let form = this.template.querySelector('lightning-record-edit-form');

    if (Object.prototype.hasOwnProperty.call(fields, 'Iban__c') && fields.Iban__c) {
      let validation = await validateIban({ iban: fields.Iban__c }).catch((error) => {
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

    form.submit(fields);
  }

  handleLoad() {
    this.stopLoading();
    const discountCombo = this.template.querySelector('lightning-combobox[data-name="discount"]');
    if (discountCombo) {
      this.selectedDiscount = discountCombo.value || this.selectedDiscount;
    }
    const pricingModelCombo = this.template.querySelector('lightning-combobox[data-name="pricingModel"]');
    if (pricingModelCombo) {
      this.selectedPricingModel = pricingModelCombo.value || this.selectedPricingModel;
    }
    const installmentsCombo = this.template.querySelector('lightning-combobox[data-name="installments"]');
    if (installmentsCombo) {
      this.selectedInstallments = installmentsCombo.value || this.selectedInstallments;
    }
    const paymentButton = this.template.querySelector('.slds-button-group .slds-button_brand');
    if (paymentButton) {
      this.selectedPaymentMethod = paymentButton.name;
    }
    this.checkForm();
  }

  handleSuccess(event) {
    this[NavigationMixin.GenerateUrl]({
      type: 'standard__recordPage',
      attributes: {
        recordId: event.detail.id,
        actionName: 'view'
      }
    }).then(async (url) => {
      if (!this.opportunity.fields.Responsible__c.value) {
        await updateRecord({
          fields: {
            Id: this.recordId,
            Responsible__c: userId
          }
        });
      }

      this.closeScreen();

      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Servicio creado',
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

  handleChange(event) {
    var el = event.currentTarget;

    if (el.dataset?.name === 'discount') {
      this.selectedDiscount = el.value;
      let input = this.template.querySelector('lightning-input-field[data-field-name="Association__c"]');
      if (el.value === 'Asociación') {
        input.disabled = false;
      } else {
        input.value = null;
        input.disabled = true;
      }
    }

    if (el.dataset?.name === 'installments') {
      this.selectedInstallments = el.value;
    }

    this.checkForm();
  }

  handlePricingModelChange(event) {
    const pricingModel = event.target.value;
    const isPercentage = pricingModel === 'Porcentaje a Resultado';

    this.selectedPricingModel = pricingModel;
    this.showPercentageField = isPercentage;
    this.showPaymentFields = !isPercentage;

    if (isPercentage) {
      this.selectedInstallments = '1';
      this.selectedPaymentMethod = '01';
    } else {
      this.selectedSuccessPercentage = null;
      this.errors = this.errors.filter((error) => !error.includes('porcentaje de éxito'));
    }

    this.checkForm();

    Promise.resolve().then(() => {
      if (isPercentage) {
        const installmentsCombo = this.template.querySelector('lightning-combobox[data-name="installments"]');
        const scheduledDateField = this.template.querySelector('lightning-input-field[field-name="ScheduledDate__c"]');
        const ibanField = this.template.querySelector('lightning-input-field[data-name="iban"]');

        if (installmentsCombo) {
          installmentsCombo.value = null;
        }
        if (scheduledDateField) {
          scheduledDateField.value = null;
        }
        if (ibanField) {
          ibanField.value = null;
        }

        const paymentMethodButtons = [...this.template.querySelectorAll('.slds-button-group button')];
        paymentMethodButtons.forEach((btn) => {
          btn.classList.remove('slds-button_brand');
          btn.classList.add('slds-button_neutral');
        });
      } else {
        const paymentMethodButtons = [...this.template.querySelectorAll('.slds-button-group button')];
        paymentMethodButtons.forEach((btn) => {
          if (btn.name === this.selectedPaymentMethod) {
            btn.classList.add('slds-button_brand');
            btn.classList.remove('slds-button_neutral');
          } else {
            btn.classList.remove('slds-button_brand');
            btn.classList.add('slds-button_neutral');
          }
        });

        const ibanField = this.template.querySelector('lightning-input-field[data-name="iban"]');
        if (ibanField) {
          if (this.selectedPaymentMethod === '01') {
            ibanField.disabled = true;
            ibanField.value = null;
          } else {
            ibanField.disabled = false;
          }
        }

        const percentageField = this.template.querySelector('lightning-input[data-name="successPercentage"]');
        if (percentageField) {
          percentageField.value = null;
        }
      }

      this.checkForm();
    });
  }

  handlePercentageChange(event) {
    const percentage = event.target.value;
    this.selectedSuccessPercentage = percentage;

    const percentageValue = parseFloat(percentage);
    if (percentageValue < 15 || percentageValue > 20) {
      if (!this.errors.some((e) => e.includes('porcentaje de éxito'))) {
        this.errors.push('El porcentaje de éxito debe estar entre 15% y 20%');
      }
    } else {
      this.errors = this.errors.filter(e => !e.includes('porcentaje de éxito'));
    }

    this.checkForm();
  }


  handleClick(event) {
    let buttons = this.template.querySelectorAll('.slds-button-group button');

    buttons.forEach((button) => {
      button.classList.remove('slds-button_brand');
      button.classList.add('slds-button_neutral');
    });

    let currentButton = event.currentTarget;
    currentButton.classList.add('slds-button_brand');
    this.selectedPaymentMethod = currentButton.name;

    let iban = this.template.querySelector('lightning-input-field[data-name="iban"]');

    if (currentButton.name === '01') {
      iban.disabled = true;
      iban.value = null;
    } else {
      iban.disabled = false;
    }

    this.checkForm();
  }

  handleError(event) {
    this.stopLoading();
    // eslint-disable-next-line no-console
    console.error('newServiceFromOpportunity error', event);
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

  closeScreen() {
    this.dispatchEvent(new CloseActionScreenEvent());
  }

  checkForm() {
    let requiredInputs = this.template.querySelectorAll(
      'lightning-input-field:not(.slds-hide):not([disabled]), lightning-combobox[data-name="discount"], lightning-input[data-name="successPercentage"]:not(.slds-hide)'
    );
    let missing = [...requiredInputs].some((input) => {
      return !input.value && !input.disabled && input?.dataset?.name !== 'iban';
    });

    if (this.showPercentageField) {
      const percentageInput = this.template.querySelector('lightning-input[data-name="successPercentage"]');
      if (!percentageInput?.value && !this.selectedSuccessPercentage) {
        missing = true;
      }
    }

    this.preventSubmit = missing;
  }
}