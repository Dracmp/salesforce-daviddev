/* eslint-disable no-case-declarations */
import { LightningElement, api, wire } from 'lwc';
import { createRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import monthsUntilToday from '@salesforce/apex/OpportunityWizardService.monthsUntilToday';
import recordTypes from '@salesforce/apex/ExternalFormService.getOpportunityRecordTypes';
import config from '@salesforce/resourceUrl/OpportunityWizardConfig';

export default class OpportunityWizardComplementoPaternidad extends LightningElement {
  currentPage = 1;
  @api accountId;
  @api action;
  opportunityId;
  _atrasos;
  configObj = {};

  get atrasos() {
    return this._atrasos ? this._atrasos + ' €' : 'Responde a las preguntas para calcular el valor';
  }

  @api
  async save() {
    console.log('save OpportunityWizardComplementoPaternidad');

    try {
      const fields = this.getFieldValues();

      fields.AccountId = this.accountId;
      fields.StageName = 'Analysing';
      fields.Source__c = '08';
      fields.Type = 'Complemento paternidad';
      fields.Name = 'Opp Complemento paternidad ';
      fields.Qualification__c = JSON.stringify({ atrasos: this._atrasos });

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
    console.log('connectedCallback OpportunityWizardComplementoPaternidad');
    
    fetch(config + "/opportunityWizardComplementoPaternidad.json")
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

    console.log('handleSuccess OpportunityWizardComplementoPaternidad');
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

      this.handleActionType(event.detail.id);

    } catch (error) {
      console.error('Error en handleSuccess:', error);
    }
  }

  handleActionType(opportunityId) {
    switch (this.action) {
      case 'save':
        this.dispatchRecordCreated(opportunityId, true);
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

  async handleChange(event) {
    console.log('handleChange OpportunityWizardComplementoPaternidad');

    try {
      const fields = this.getFieldValues();

      if (event.currentTarget?.fieldName === 'FechaResolucionSentenciaPaternidad__c') {
        this.setPopoverState(fields.FechaResolucionSentenciaPaternidad__c);
      }

      this.validateForm();

      if (
        fields.NumeroHijosComplementoPaternidad__c &&
        fields.FechaResolucionSentenciaPaternidad__c &&
        fields.ImportePensionReconocido__c
      ) {
        await this.calculateAtrasos(fields);
      } else {
        this._atrasos = null;
      }
    } catch (error) {
      console.error('Error en handleChange:', error);
      this._atrasos = null;
    }
  }

  async calculateAtrasos(fields) {
    try {
      let percentage = 0;

      switch (fields.NumeroHijosComplementoPaternidad__c) {
        case '2':
          percentage = 0.05;
          break;
        case '3':
          percentage = 0.1;
          break;
        case '4 o más':
          percentage = 0.15;
          break;
        default:
          console.warn('Número de hijos no reconocido');
          return;
      }

      let months = await monthsUntilToday({ 
        startDate: new Date(fields.FechaResolucionSentenciaPaternidad__c) 
      });

      months = months + 2 * Math.trunc(months / 12);

      this._atrasos = fields.ImportePensionReconocido__c * percentage * months;

      console.log('Atrasos calculados:', this._atrasos);
    } catch (error) {
      console.error('Error calculando atrasos:', error);
      this._atrasos = null;
    }
  }

  @wire(recordTypes)
  recTypes;

  validateForm() {
    console.log('validateForm OpportunityWizardComplementoPaternidad');

    try {
      const fields = this.getFieldValues();

      const hasRequiredFields = !!(
        fields?.PrestacionPaternidad__c &&
        fields?.NumeroHijosComplementoPaternidad__c &&
        fields?.FechaResolucionSentenciaPaternidad__c &&
        fields?.ImportePensionReconocido__c
      );

      const isDateInRange = fields?.FechaResolucionSentenciaPaternidad__c ?
        !(
          new Date(2016, 0, 1) > new Date(fields.FechaResolucionSentenciaPaternidad__c) ||
          new Date(2021, 1, 3) < new Date(fields.FechaResolucionSentenciaPaternidad__c)
        ) : false;

      const isInvalid = !hasRequiredFields || !isDateInRange;

      console.log('Validación:', {
        hasRequiredFields,
        isDateInRange,
        isInvalid
      });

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

  setPopoverState(fecha) {
    console.log('setPopoverState:', fecha);

    if (!fecha) {
      return;
    }

    try {
      if (!this.refs || !this.refs.popover) {
        console.warn('Referencia popover no disponible');
        return;
      }

      const popoverElement = this.refs.popover;
      
      const isOutOfRange = 
        new Date(2016, 0, 1) > new Date(fecha) || 
        new Date(2021, 1, 3) < new Date(fecha);

      console.log('Fecha fuera de rango:', isOutOfRange);

      if (isOutOfRange) {
        popoverElement.classList.remove('slds-hide');
      } else {
        popoverElement.classList.add('slds-hide');
      }
    } catch (error) {
      console.error('Error en setPopoverState:', error);
    }
  }
}