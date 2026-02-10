/* eslint-disable no-case-declarations */
import { LightningElement, api, wire } from 'lwc';
import { getRecord, createRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import calendlyUrl from '@salesforce/apex/OpportunityWizardService.getCalendlyUrl';
import sendMail from '@salesforce/apex/OpportunityWizardService.sendBookingMail';
import addWorkingDays from '@salesforce/apex/ExternalFormService.addWorkingDays';
import recordTypes from '@salesforce/apex/ExternalFormService.getOpportunityRecordTypes';
import config from '@salesforce/resourceUrl/OpportunityWizardConfig';

export default class OpportunityWizardDespido extends LightningElement {
  @api accountId;
  @api action;
  opportunityId;
  _province;
  configObj = {};
  fees = [];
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
      }

      inputFields.forEach((field) => {
        if (field.fieldName) {
          fields[field.fieldName] = field.value;
        }
      });

      if (fields?.DissmisalDate__c && this._province && ('FinePlazo__c' in fields)) {

        if (!this.refs || !this.refs.plazo) {
          console.warn('Referencia plazo no disponible todavía');
          return;
        }

        const plazoValue = await addWorkingDays({
          province: this._province,
          startDate: fields.DissmisalDate__c,
          daysToAdd: 20
        });

        if (this.refs && this.refs.plazo) {
          this.refs.plazo.value = plazoValue;
          this.setPopoverState(plazoValue);
          this.validateForm();
        }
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
      fields.Type = 'Despido';
      fields.Name = 'Opp Despido ';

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
    fetch(config + "/opportunityWizardDespido.json")
      .then((response) => {
        if (!response.ok) {
          throw new Error('Error al cargar configuración');
        }
        return response.json();
      })
      .then((data) => {
        console.log('Config cargada:', data);
        this.configObj = data;
      })
      .catch((error) => {
        console.error('Error cargando config:', error);
        this.configObj = {
          fees: [],
          pricebookEntryId: null,
          price: 0
        };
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

      const hasRequiredFields = !!(
        fields?.DissmisalDate__c &&
        fields?.HiringDate__c &&
        fields?.TipoDespidoBp5__c &&
        fields?.SalarioBruto__c &&
        fields?.Motivo_Contrataci_n__c
      );

      const isOutOfDeadline = fields?.FinePlazo__c && 
        (new Date() > new Date(fields.FinePlazo__c));

      const isInvalid = !hasRequiredFields || isOutOfDeadline;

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

  setPopoverState(plazo) {    
    if (!plazo) {
      return;
    }

    try {
      if (!this.refs || !this.refs.popover) {
        console.warn('Referencia popover no disponible');
        return;
      }

      const popoverElement = this.refs.popover;
      const isOutOfDeadline = new Date() > new Date(plazo);

      if (isOutOfDeadline) {
        popoverElement.classList.remove('slds-hide');
      } else {
        popoverElement.classList.add('slds-hide');
      }
    } catch (error) {
      console.error('Error en setPopoverState:', error);
    }
  } 
}