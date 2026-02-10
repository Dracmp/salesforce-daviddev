/* eslint-disable no-case-declarations */
import { LightningElement, api, wire } from 'lwc';
import { createRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import calendlyUrl from '@salesforce/apex/OpportunityWizardService.getCalendlyUrl';
import sendMail from '@salesforce/apex/OpportunityWizardService.sendBookingMail';
import recordTypes from '@salesforce/apex/ExternalFormService.getOpportunityRecordTypes';
import config from '@salesforce/resourceUrl/OpportunityWizardConfig';

export default class OpportunityWizardRevisionOficio extends LightningElement {
  @api accountId;
  @api action;
  opportunityId;
  configObj = {};

  @api
  async save() {
    console.log('save OpportunityWizardRevisionOficio');

    try {
      const fields = this.getFieldValues();

      fields.AccountId = this.accountId;
      fields.StageName = 'Negotiating';
      fields.Source__c = '08';
      fields.Type = 'Revision de oficio';
      fields.Name = 'Opp Revisión oficio ';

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

  getFieldValues() {
    const fields = {};
    const inputFields = this.template.querySelectorAll('lightning-input-field');
    
    if (inputFields && inputFields.length > 0) {
      inputFields.forEach((field) => {
        if (field.fieldName && field.value !== undefined) {
          fields[field.fieldName] = field.value;
        }
      });
    }
    
    return fields;
  }

  connectedCallback() {
    console.log('connectedCallback OpportunityWizardRevisionOficio');
    
    fetch(config + "/opportunityWizardRevisionOficio.json")
      .then((response) => {
        if (!response.ok) {
          throw new Error('Error al cargar configuración');
        }
        return response.json();
      })
      .then((data) => {
        console.log('Configuración cargada:', data);
        this.configObj = data;
      })
      .catch((error) => {
        console.error('Error cargando configuración:', error);
        this.configObj = {
          pricebookEntryId: null,
          price: 0
        };
      });
  }

  async handleSuccess(event) {
   
    console.log('handleSuccess OpportunityWizardRevisionOficio');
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
      } else {
        console.warn('Configuración de pricebook no disponible');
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
        console.log('No action specified');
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
  }

  async handleChange() {
    console.log('handleChange OpportunityWizardRevisionOficio');
    
    requestAnimationFrame(() => {
      this.validateForm();      
    });
  }

  @wire(recordTypes)
  recTypes;

  validateForm() {
    console.log('validateForm OpportunityWizardRevisionOficio');

    try {
      const fields = this.getFieldValues();

      const hasRequiredFields = !!(
        fields?.NotificationDate__c && 
        fields?.ActualIPGrade__c && 
        fields?.ImportePensionReconocido__c
      );

      const isInvalid = !hasRequiredFields;

      console.log('Validación:', {
        hasRequiredFields,
        isInvalid,
        fields
      });

      this.dispatchPreventNext(isInvalid);
    } catch (error) {
      console.error('Error en validateForm:', error);
      this.dispatchPreventNext(true);
    }
  }

  dispatchPreventNext(preventNext) {
    if (!this.isComponentDestroyed) {
      this.dispatchEvent(
        new CustomEvent('preventnext', {
          detail: preventNext
        })
      );
    }
  }
}