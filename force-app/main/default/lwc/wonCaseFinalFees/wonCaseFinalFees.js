import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { updateRecord } from 'lightning/uiRecordApi';
import insertPayments from '@salesforce/apex/WonCaseFinalFeesController.savePaymentsDtos';
import getServiceByOpportunity from '@salesforce/apex/WonCaseFinalFeesController.getServiceByOpportunity';

const CASE_FIELDS = [
  'CaseRecord__c.Lawyer__c',
  'CaseRecord__c.Opportunity__c',
  'CaseRecord__c.Cliente__r.PersonContactId',
  'CaseRecord__c.Cliente__r.LastName',
  'CaseRecord__c.Cliente__r.PersonBirthdate',
  'CaseRecord__c.Opportunity__r.RecordType.DeveloperName',
  'CaseRecord__c.Opportunity__r.BuyerPersona__c'
];

const CONTINGENCIES = new Map([
  ['01', 14],
  ['02', 14],
  ['03', 12],
  ['04', 12]
]);

const PHASES = new Map([
  ['01', 0.2],
  ['02', 0.22],
  ['03', 0.24],
  ['04', 0.26],
  ['05', 0.1],
  ['06', 0.15]
]);

export default class WonCaseFinalFees extends NavigationMixin(LightningElement) {
  @api recordId;
  @track errors = [];
  preventSubmit = true;

  caseRecord;
  caseRecordError;
  serviceRecord;
  serviceRecordError;

  optionsIp = [
    { label: 'Inicial', value: '01' },
    { label: 'RP', value: '02' },
    { label: 'Sentencia', value: '03' },
    { label: 'TSJ', value: '04' }
  ];

  optionsDespido = [
    { label: 'Conciliación', value: '05' },
    { label: 'Judicial', value: '06' }
  ];

  @wire(getRecord, {
    recordId: '$recordId',
    fields: CASE_FIELDS
  })
  handleCaseRecord({ error, data }) {
    if (data) {
      this.caseRecord = data;
      this.caseRecordError = undefined;
    } else if (error) {
      this.caseRecord = undefined;
      this.caseRecordError = error;
      console.error('wonCaseFinalFees case load error', error);
    }
    this.scheduleFormValidation();
  }

  @wire(getServiceByOpportunity, { opportunityId: '$opportunityId' })
  handleServiceRecord({ error, data }) {
    if (data) {
      this.serviceRecord = data;
      this.serviceRecordError = undefined;
    } else if (error) {
      this.serviceRecord = undefined;
      this.serviceRecordError = error;
      console.error('wonCaseFinalFees service load error', error);
    }
    this.scheduleFormValidation();
  }

  get serviceId() {
    return this.serviceRecord?.Id;
  }

  get opportunityBuyerPersona() {
    return this.caseRecord?.fields?.Opportunity__r?.value?.fields?.BuyerPersona__c?.value;
  }

  get opportunityId() {
    return this.caseRecord?.fields?.Opportunity__c?.value;
  }

  get age() {
    if (this.caseRecord?.fields?.Cliente__r?.value?.fields?.PersonBirthdate?.value) {
      let birthdate = new Date(this.caseRecord.fields.Cliente__r.value.fields.PersonBirthdate.value);
      let today = new Date();
      let age = today.getFullYear() - new Date(birthdate).getFullYear();
      let m = today.getMonth() - new Date(birthdate).getMonth();
      if (m < 0 || (m === 0 && today.getDate() < new Date(birthdate).getDate())) {
        age--;
      }
      return age;
    }
    return 0;
  }

  get degrees() {
    return new Map([
      ['01', 1.45],
      ['02', 1],
      ['03', this.age < 55 ? 0.55 : 0.75],
      ['04', 0.75]
    ]);
  }

  get isIp() {
    let developerNames = [
      '01',
      '08',
      '04',
      '11',
      '09',
      '03'
    ];
    return developerNames.includes(this.opportunityBuyerPersona);
  }

  get isDespido() {
    return this.opportunityBuyerPersona === '05';
  }

  get isOtro() {
    return this.opportunityBuyerPersona === '99';
  }

  get isEsther() {
    return this.opportunityBuyerPersona === '10';
  }

  get isSeguroVida() {
    return this.opportunityBuyerPersona === '06';
  }

  get isComplementoPaternidad() {
    return this.opportunityBuyerPersona === '16';
  }

  get isPricingAResultado() {
    return this.serviceRecord?.PricingModel__c === 'Porcentaje a Resultado';
  }

  get successPercentageDisplay() {
    const percentage = this.serviceRecord?.SuccessPercentage__c || 0.15;
    return (percentage * 100).toFixed(2);
  }

  get hasKnownScenario() {
    return (
      this.isIp ||
      this.isDespido ||
      this.isOtro ||
      this.isEsther ||
      this.isSeguroVida ||
      this.isComplementoPaternidad
    );
  }

  get shouldShowUnknownScenarioMessage() {
    return !!this.caseRecord && !this.hasKnownScenario && !this.caseRecordError;
  }

  get hasCaseLoadError() {
    return !!this.caseRecordError;
  }

  get caseLoadErrorMessage() {
    return (
      this.caseRecordError?.body?.message ||
      this.caseRecordError?.message ||
      'Se ha producido un error al obtener la información del expediente.'
    );
  }

  scheduleFormValidation() {
    Promise.resolve().then(() => {
      if (this.isConnected) {
        this.checkForm();
      }
    });
  }

  async submitForm() {
    this.errors = [];
    this.startLoading();
    if (this.shouldShowUnknownScenarioMessage || this.caseRecordError) {
      this.stopLoading();
      return;
    }
    let inputs = this.template.querySelectorAll('lightning-input-field');

    let fields = [...inputs]
      .filter((input) => {
        return !input.disabled;
      })
      .reduce((result, input) => {
        result[input.fieldName] = input.value;
        return result;
      }, {});

    fields.Oportunidad__c = this.caseRecord?.fields?.Opportunity__c?.value;
    fields.Expediente__c = this.recordId;
    fields.PersonAccount__c = this.caseRecord?.fields?.Cliente__r?.value?.fields?.PersonContactId?.value;
    fields.Type__c = '02';
    fields.Abogado__c = this.caseRecord?.fields?.Lawyer__c?.value;
    fields.Fecha_pedido__c = new Date().toISOString().substring(0, 10);

    let form = this.template.querySelector('lightning-record-edit-form');

    let accountName = this.caseRecord?.fields?.Cliente__r?.value?.fields?.LastName?.value;
    let today = new Date();
    let formattedDate = today.getUTCFullYear() + '-' + today.getUTCMonth() + '-' + today.getUTCDate();

    if (this.isIp) {
      let percentage = this.degrees.get(fields.RecognizedDegree__c);

      if (fields.HadRecognizedDegree__c) {
        percentage -= this.degrees.get(fields.PreviousDegree__c);
      }

      fields.WonPhase__c = this.template.querySelector('lightning-combobox[data-name="phase"]')?.value;

      let finalRegulatoryBase =
        fields.PensionRegulatoryBase__c *
        percentage *
        CONTINGENCIES.get(fields.Contingency__c) *
        PHASES.get(fields.WonPhase__c);

      fields.Precio__c = Math.max(finalRegulatoryBase, 2000);
      fields.Name = 'Pedido IP ' + formattedDate + ' ' + accountName;
      fields.Clase_Servicio__c = 'IP';
    }

    if (this.isDespido) {
      fields.WonPhase__c = this.template.querySelector('lightning-combobox[data-name="phase"]')?.value;
      const service = this.serviceRecord;
      const pricingModel = service?.PricingModel__c;

      if (pricingModel === 'Porcentaje a Resultado') {
        const successPercentage = service?.SuccessPercentage__c || 0.15;
        fields.Precio__c = successPercentage * fields.CompensationAmount__c;
      } else {
        fields.Precio__c = PHASES.get(fields.WonPhase__c) * fields.CompensationAmount__c;
      }
      fields.Name = 'Pedido Despido ' + formattedDate + ' ' + accountName;
      fields.Clase_Servicio__c = 'Despido';
    }

    if (this.isOtro) {
      fields.Precio__c = 1200 * 1.21;
      fields.Name = 'Pedido Otro ' + formattedDate + ' ' + accountName;
      fields.Clase_Servicio__c = 'Otros';
    }

    if (this.isSeguroVida) {
      fields.Precio__c = fields.CompensationAmount__c * 0.15;
      fields.Name = 'Pedido SV ' + formattedDate + ' ' + accountName;
      fields.Clase_Servicio__c = 'Seguro de vida';
    }

    if (this.isComplementoPaternidad) {
      fields.Precio__c = fields.CompensationAmount__c * 0.15;
      fields.Name = 'Pedido Complemento Paternidad ' + formattedDate + ' ' + accountName;
      fields.Clase_Servicio__c = 'Complemento paternidad';
    }

    if (this.hasErrors) {
      this.stopLoading();
      return;
    }

    form.submit(fields);
  }

  handleChange(event) {
    var field = event.currentTarget;

    switch (field.fieldName) {
      case 'HadRecognizedDegree__c': {
        let prevDegreeField = this.template.querySelector('lightning-input-field[data-name="PreviousDegree__c"]');
        prevDegreeField.disabled = !field.value;
        prevDegreeField.value = field.value ? prevDegreeField.value : null;
        break;
      }

      default:
        break;
    }
    this.checkForm();
  }

  handleLoad() {
    this.stopLoading();
    this.checkForm();
  }

  handleSuccess(event) {
    const service = this.serviceRecord;
    const pricingModel = service?.PricingModel__c;

    if (this.isDespido && pricingModel === 'Porcentaje a Resultado') {
      const finalPrice = event.detail.fields.Precio__c.value;
      const pedidoId = event.detail.id;

      this.updateServicePrice(this.serviceId, finalPrice);

      const paymentsCount = service?.Payments__c || 1;
      const scheduledDate = service?.ScheduledDate__c || new Date().toISOString().split('T')[0];
      const paymentMethod = service?.PaymentMethod__c || '01';
      const iban = service?.Iban__c;
      const accountId = service?.Account__c;
      const lawyerId = this.caseRecord?.fields?.Lawyer__c?.value;

      this.createFinalPayments(
        this.serviceId,
        finalPrice,
        pedidoId,
        accountId,
        lawyerId,
        paymentMethod,
        iban,
        scheduledDate,
        paymentsCount
      );
    }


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
          title: 'Pedido creado',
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

  handleError(event) {
    this.stopLoading();
    const message = event?.detail?.message || 'Se ha producido un error al cargar el formulario.';
    this.errors = [message];
    // eslint-disable-next-line no-console
    console.error('wonCaseFinalFees form error', event);
  }

  async updateServicePrice(serviceId, finalPrice) {
    try {
      await updateRecord({
        fields: {
          Id: serviceId,
          Precio__c: finalPrice
        }
      });
    } catch (error) {
      console.error('Error updating service price:', error);
    }
  }

  async createFinalPayments(serviceId, finalPrice, pedidoId, accountId, lawyerId, paymentMethod, iban, scheduledDate, installments) {
    try {
      const honorariosIVA = finalPrice * 1.21;
      const paymentAmount = honorariosIVA / installments;

      let payments = [];
      for (let i = 0; i < installments; i++) {
        const status = paymentMethod === '01' || (paymentMethod === '02' && iban) ? '02' : '01';

        const baseDate = new Date(scheduledDate);
        baseDate.setMonth(baseDate.getMonth() + i);
        const scheduledDateStr = baseDate.toISOString().split('T')[0];

        payments.push({
          Service__c: serviceId,
          Pedido__c: pedidoId,
          PaymentAmount__c: paymentAmount,
          //ScheduledDate__c: scheduledDateStr,
          Account__c: accountId,
          PaymentMethod__c: paymentMethod,
          Status__c: status,
          Lawyer__c: lawyerId
        });
      }

      await insertPayments({ payments: payments });
    } catch (error) {
      console.error('Error creating final payments:', error);
    }
  }

  closeScreen() {
    this.dispatchEvent(new CloseActionScreenEvent());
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

  checkForm() {
    if (this.caseRecordError) {
      this.preventSubmit = true;
      return;
    }

    if (this.shouldShowUnknownScenarioMessage) {
      this.preventSubmit = true;
      return;
    }

    if (this.isOtro || this.isEsther) {
      this.preventSubmit = false;
      return;
    }

    let requiredInputs = this.template.querySelectorAll('lightning-input-field:not(.slds-hide), lightning-input');
    this.preventSubmit = [...requiredInputs].some((input) => {
      return !input.value && !input.disabled && Object.prototype.hasOwnProperty.call(input?.dataset, 'required');
    });
  }
}