/* eslint-disable no-case-declarations */
import { LightningElement, api, wire } from 'lwc';
import { getRecord, createRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import calendlyUrl from '@salesforce/apex/OpportunityWizardService.getCalendlyUrl';
import sendMail from '@salesforce/apex/OpportunityWizardService.sendBookingMail';
import recordTypes from '@salesforce/apex/ExternalFormService.getOpportunityRecordTypes';
import config from '@salesforce/resourceUrl/OpportunityWizardConfig';

export default class OpportunityWizardDiscapacidad extends LightningElement {
  @api accountId;
  @api action;
  opportunityId;
  hasIp;
  hasPreviousIp;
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
      fields.Type = 'Discapacidad';
      fields.Name = 'Opp Discapacidad ';
      fields.Qualification__c = JSON.stringify([
          {
              label: "¿Tienes ya reconocida una incapacidad permanente?",
              answer: this.hasIp
          },
          {
              label: "¿Has solicitado alguna vez el grado de discapacidad y te ha venido denegado o ya tienes reconocido un grado de discapacidad previo?",
              answer: this.hasPreviousIp
          }
      ]);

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
    fetch(config + "/opportunityWizardDiscapacidad.json")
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

  @wire(getRecord, { recordId: '$accountId', fields: ['Account.Province__pc'] })
  account;

  @wire(recordTypes)
  recTypes;

  handleChange(event) {
    switch (event.currentTarget.dataset.name) {
      case 'hasIp':
        this.hasIp = event.currentTarget.value;
        break;
      case 'hasPreviousIp':
        this.hasPreviousIp = event.currentTarget.value;
        break;
      default:
        break;
    }

    this.validateForm();
  }

  validateForm() {
    try {
      const motivoContratacion = this.template.querySelector('lightning-input-field[data-name="motivoContratacion"]').value;

      const isInvalid = !(this.hasIp && this.hasPreviousIp && motivoContratacion);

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