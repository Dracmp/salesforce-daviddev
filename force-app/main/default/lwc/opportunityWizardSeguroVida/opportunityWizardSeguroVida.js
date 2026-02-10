/* eslint-disable no-case-declarations */
import { LightningElement, api, wire } from 'lwc';
import { getRecord, createRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import calendlyUrl from '@salesforce/apex/OpportunityWizardService.getCalendlyUrl';
import sendMail from '@salesforce/apex/OpportunityWizardService.sendBookingMail';
import recordTypes from '@salesforce/apex/ExternalFormService.getOpportunityRecordTypes';
import config from '@salesforce/resourceUrl/OpportunityWizardConfig';

export default class OpportunityWizardSeguroVida extends LightningElement {
  @api accountId;
  @api action;
  opportunityId;
  hasConditions;
  hasPaid;
  hasReason;
  contingencia;
  configObj = {};
  fees = [];

  @api
  async save() {
    try {
      const fields = {};
      const inputFields = this.template.querySelectorAll('lightning-input-field');

      inputFields.forEach((field) => {
        if (field.fieldName) {
          fields[field.fieldName] = field.value;
        }
      });

      fields.AccountId = this.accountId;
      fields.StageName = 'Negotiating';
      fields.Source__c = '08';
      fields.Type = 'Seguro de vida';
      fields.Name = 'Opp Seguro Vida ';
      fields.Qualification__c = JSON.stringify([
        {
          label: '¿Tienes las condiciones particulares del seguro y las condiciones generales?',
          answer: this.hasConditions
        },
        {
          label: '¿Ha pagado los recibos hasta la fecha de reconocimiento de IP o fallecimiento?',
          answer: this.hasPaid
        },
        {
          label: 'Explique brevemente la situación, ¿Ha reclamado ya a la compañía de seguros?',
          answer: this.hasReason
        }
      ]);

      if (this.recTypes?.data && Object.hasOwn(this.recTypes.data, 'Valoracion')) {
        fields.RecordTypeId = this.recTypes.data.Valoracion.Id;
      }

      const d = new Date();
      const utc = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
      utc.setUTCDate(utc.getUTCDate() + 7);
      fields.CloseDate = utc.toISOString().split('T')[0];

      if (!this.isNotFallecimiento) {
        fields.ActualIPGrade__c = null;
      }

      const form = this.template.querySelector('lightning-record-edit-form');
      if (form) {
        form.submit(fields);
      } else {
        throw new Error('Formulario no encontrado');
      }    
    } catch (error) {
      console.error('Error en save:', error);
    }
  }

  connectedCallback() {
    fetch(config + "/opportunityWizardSeguroVida.json")
      .then((response) => response.json())
      .then((data) => {
        this.configObj = data;
      })
      .catch((error) => {
        console.error(error);
      });
  }

  async handleSuccess(event) {
    this.opportunityId = event.detail.id;

    try {
      if (this.configObj.pricebookEntryId && this.configObj.price) {
        const itemId = await createRecord({
          apiName: 'OpportunityLineItem',
          fields: {
            OpportunityId: event.detail.id,
            PricebookEntryId: this.configObj.pricebookEntryId,
            Quantity: 1,
            UnitPrice: this.configObj.price
          }
        });
      }
      await this.handleActionType(event.detail.id);

    } catch (error) {
      console.error('Error en handleSuccess:', error);
    }    
  }

  async handleActionType(opportunityId) {
    switch (this.action) {
      case 'pay':
        try {
          const url = await calendlyUrl({ opportunityId });
          if (url) {
            window.open(url, '_blank');
          }
          this.dispatchRecordCreated(opportunityId, true);
        } catch (error) {
          console.error('Error en action pay:', error);
          throw error;
        }
        break;

      case 'save':
        try {
          await sendMail({ opportunityId });
          this.dispatchRecordCreated(opportunityId, true);
        } catch (error) {
          console.error('Error en action save:', error);
          throw error;
        }
        break;

      default:
        break;
    }

    this.dispatchEvent(
      new ShowToastEvent({
        title: 'Operación realizada con éxito',
        message: 'Oportunidad creada correctamente',
        variant: 'success'
      })
    );
  }

  dispatchRecordCreated(recordId, doRedirect) {
    this.dispatchEvent(
      new CustomEvent('recordcreated', {
        detail: {
          recordId,
          doRedirect
        }
      })
    );
  }

  handleError(event) {
    console.error('Error en formulario:', event.detail);
  }

  handleLoad(event) {
    console.log('Formulario cargado:', event.detail);
    this.inPersonAvailable();
  }

  inPersonAvailable() {
    const provinceValue = this.account?.data?.fields?.Province__pc?.value;
    
    if (!provinceValue) {
      return false;
    }
    
    return provinceValue === '28' || provinceValue === '08';
  }

  get isNotFallecimiento() {
    return this.contingencia !== '01';
  }

  @wire(getRecord, { recordId: '$accountId', fields: ['Account.Province__pc'] })
  account;

  @wire(recordTypes)
  recTypes;

  handleChange(event) {
    switch (event.currentTarget.dataset.name) {
      case 'hasConditions':
        this.hasConditions = event.currentTarget.value;
        break;
      case 'hasPaid':
        this.hasPaid = event.currentTarget.value;
        break;
      case 'hasReason':
        this.hasReason = event.currentTarget.value;
        break;
      case 'contingencia':
        this.contingencia = event.currentTarget.value;
        break;
      default:
        break;
    }

    this.validateForm();
  }

  validateForm() {
    try {
      const fields = {};
      const inputFields = this.template.querySelectorAll('lightning-input-field');

      if (!inputFields || inputFields.length === 0) {
        this.dispatchPreventNext(true);
        return;
      }

      inputFields.forEach((field) => {
        if (field.fieldName) {
          fields[field.fieldName] = field.value;
        }
      });

      const isInvalid = !(
        this.hasConditions &&
        this.hasPaid &&
        this.hasReason &&
        fields?.InsuranceType__c &&
        fields?.InsurancesContingencies__c &&
        fields?.NotificationDate__c &&
        fields?.InsuranceContractDate__c ||
        (this.isNotFallecimiento && !fields?.ActualIPGrade__c)
      );

      this.dispatchPreventNext(isInvalid);

    } catch (error) {
      console.error('Error en validateForm:', error);
      this.dispatchPreventNext(true);
    }
  }

  dispatchPreventNext(preventNext) {
    this.dispatchEvent(
      new CustomEvent('preventnext', {
        detail: preventNext
      })
    );
  }
}