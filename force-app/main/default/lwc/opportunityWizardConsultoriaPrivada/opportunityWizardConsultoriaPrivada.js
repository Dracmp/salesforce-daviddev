/* eslint-disable no-case-declarations */
import { LightningElement, api, wire } from 'lwc';
import { getRecord, createRecord } from 'lightning/uiRecordApi';
import { loadStyle } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import calendlyUrl from '@salesforce/apex/OpportunityWizardService.getCalendlyUrl';
import sendMail from '@salesforce/apex/OpportunityWizardService.sendBookingMail';
import style from '@salesforce/resourceUrl/OpportunityWizardPremiumStyle';
import recordTypes from '@salesforce/apex/ExternalFormService.getOpportunityRecordTypes';
import config from '@salesforce/resourceUrl/OpportunityWizardConfig';

export default class OpportunityWizardConsultoriaPrivada extends LightningElement {
  @api accountId;
  @api action;
  account = {};
  selectedPrice;
  opportunityId;
  documentation;
  plans = [];

 inPersonAvailable() {    
    const provinceValue = this.account?.data?.fields?.Province__pc?.value;
    
    if (!provinceValue) {
      return false;
    }
    
    return provinceValue === '28' || provinceValue === '08';
  }

  connectedCallback() {
    loadStyle(this, style)
      .then()
      .catch((error) => {
        console.error(error);
      });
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
      fields.StageName = 'Negotiating';
      fields.Source__c = '08';
      fields.Type = 'CP';
      fields.Name = 'Opp CP ';
      fields.InPersonBooking__c = this.refs.appointment && this.refs.appointment.checked;
      fields.Pricebook2Id = this.selectedPrice.pricebookId;
      fields.Qualification__c = JSON.stringify({
        label: '¿De qué documentación dispones respecto a la consulta?',
        answer: this.documentation
      });

      if (this.recTypes?.data && Object.hasOwn(this.recTypes.data, 'Direct')) {
        fields.RecordTypeId = this.recTypes.data.Direct.Id;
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

  @wire(getRecord, { recordId: '$accountId', fields: ['Account.Province__pc', 'Account.PremiumId__pr.PrivateConsultationURL__c'] })
  wiredAccount({ error, data }) {
    if (data) {
      this.account = data;
      fetch(config + "/opportunityWizardConsultoriaPrivada.json")
      .then((response) => response.json())
      .then((result) => {
        debugger;
        this.plans = result.plans.filter(plan => {
          return !plan.isPremium || (plan.isPremium && data?.fields?.PremiumId__pr?.value?.fields?.PrivateConsultationURL__c?.value)
        });
      })
      .catch((e) => {
        console.error(e);
      });
    }
    if (error) {
      console.error(error);
    }
  }

  async handleSuccess(event) {
    this.opportunityId = event.detail.id;

    try {
      if (this.selectedPrice.pricebookEntryId && this.selectedPrice.price) {
        const itemId = await createRecord({
          apiName: 'OpportunityLineItem',
          fields: {
            OpportunityId: event.detail.id,
            PricebookEntryId: this.selectedPrice.pricebookEntryId,
            Quantity: 1,
            UnitPrice: this.selectedPrice.price
          }
        });
        console.log('OpportunityLineItem creado:',itemId);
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
          sendMail({ opportunityId });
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

  handleClick(event) {
    var buttons = [...this.template.querySelectorAll("lightning-button[data-name='plan']")];

    buttons.forEach((button) => {
      button.variant = 'neutral';
      button.label = 'Seleccionar';
    });

    event.currentTarget.variant = 'brand';
    event.currentTarget.label = 'Seleccionado';

    this.selectedPrice = event.currentTarget.dataset;
    this.validateForm();
  }

  handleChange(event) {
    switch (event.currentTarget.dataset.name) {
      case 'documentation':
        this.documentation = event.currentTarget.value;
        break;
      default:
        break;
    }
    this.validateForm();
  }

  @wire(recordTypes)
  recTypes;

  validateForm() {
    try {
      console.log('validateForm OpportunityWizardCP');

      const documentation = this.template.querySelector('lightning-input[data-name="documentation"]').value;
      const motivoContratacion = this.template.querySelector('lightning-input-field[data-name="motivoContratacion"]').value;

      const isInvalid = !(documentation && motivoContratacion && this.selectedPrice);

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