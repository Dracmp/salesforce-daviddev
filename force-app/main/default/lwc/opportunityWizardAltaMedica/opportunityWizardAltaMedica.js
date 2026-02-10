/* eslint-disable no-case-declarations */
import { LightningElement, api, wire } from 'lwc';
import { getRecord, createRecord } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import calendlyUrl from '@salesforce/apex/OpportunityWizardService.getCalendlyUrl';
import sendMail from '@salesforce/apex/OpportunityWizardService.sendBookingMail';
import addWorkingDays from '@salesforce/apex/ExternalFormService.addWorkingDays';
import recordTypes from '@salesforce/apex/ExternalFormService.getOpportunityRecordTypes';
import config from '@salesforce/resourceUrl/OpportunityWizardConfig';

export default class OpportunityWizardAltaMedica extends NavigationMixin(LightningElement) {
  @api accountId;
  @api action;
  opportunityId;
  configObj = {};
  fees = [];
  _province;
  isRendered = false;

  @api
  get province() {
    return this._province;
  }

  set province(value) {
    this._province = value;
    if (this.isRendered) {
      setTimeout(() => {
        this.calculateDeadline();
      }, 0);
    }
  }

  renderedCallback() {
    this.isRendered = true;
  }

  @api
  async calculateDeadline() {
    try {
      const fields = {};
      const inputFields = this.template.querySelectorAll('lightning-input-field');

      if (!inputFields || inputFields.length === 0) {
        console.warn('No se encontraron campos input');
        return;
      };

      inputFields.forEach((field) => {
        if (field.fieldName) {
          fields[field.fieldName] = field.value;
        }
      });

      if (fields?.MedicalDischargeDate__c && this._province && ('FinePlazo__c' in fields)) {
        [...this.template.querySelectorAll('lightning-input-field')].filter((field) => {
          return field.fieldName === 'FinePlazo__c';
        })[0].value = await addWorkingDays({
          province: this._province,
          startDate: fields.MedicalDischargeDate__c,
          daysToAdd: 11
        });
      }
    } catch (error) {
      console.error('Error en calculateDeadline:', error);
    }
  }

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
      fields.StageName = 'Analysing';
      fields.Source__c = '08';
      fields.Type = 'Alta medica';
      fields.Name = 'Opp Alta médica ';

      if (this.recTypes?.data && Object.hasOwn(this.recTypes.data, 'Valoracion')) {
        fields.RecordTypeId = this.recTypes.data.Valoracion.Id;
      }

      const d = new Date();
      const utc = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
      utc.setUTCDate(utc.getUTCDate() + 7);
      fields.CloseDate = utc.toISOString().split('T')[0];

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
    fetch(config + "/opportunityWizardAltaMedica.json")
      .then((response) => response.json())
      .then((data) => {
        this.configObj = data;
      })
      .catch((error) => {
        console.error('Error cargando config:', error);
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
        console.log('OpportunityLineItem creado:', itemId);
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
          await sendMail({ opportunityId: this.opportunityId });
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

  async handleChange() {
    requestAnimationFrame(() => {
      this.calculateDeadline();
      this.validateForm();
    });
  }

  inPersonAvailable() {
   const provinceValue = this.account?.data?.fields?.Province__pc?.value;
    
    if (!provinceValue) {
      return false;
    }
    
    return provinceValue === '28' || provinceValue === '08';
  }

  @wire(getRecord, { recordId: '$accountId', fields: ['Account.Province__pc'] })
  account;

  @wire(recordTypes)
  recTypes;

  validateForm() {
    try {
      const medicalDischargeDate = this.template.querySelector('lightning-input-field[data-name="medicalDischargeDate"]').value;
      const isInvalid = !(medicalDischargeDate);
     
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