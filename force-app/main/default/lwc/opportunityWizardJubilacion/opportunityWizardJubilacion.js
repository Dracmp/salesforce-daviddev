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

export default class OpportunityWizardJubilacion extends LightningElement {
  currentPage = 1;
  @api accountId;
  @api action;
  selectedPrice;
  opportunityId;
  plans = [];
  questions = [
    {
      code: 'Q1',
      label: '¿Tienes hijos?',
      isAccountField: false,
      isOpportunityField: false,
      answer: null
    },
    {
      code: 'Q2',
      label: '¿Cuántos hijos?',
      isAccountField: false,
      isOpportunityField: false,
      answer: null
    },
    {
      code: 'Q3',
      label: '¿Nivel de estudios?',
      isAccountField: false,
      isOpportunityField: true,
      apiName: 'Educational_Level__c',
      answer: null
    },
    {
      code: 'Q4',
      label: '¿Profesión?',
      isAccountField: true,
      isOpportunityField: false,
      apiName: 'Profession__pc',
      answer: null
    },
    {
      code: 'Q5',
      label: '¿Tipo de jubilación?',
      isAccountField: false,
      isOpportunityField: true,
      apiName: 'Retirement_Type__c',
      answer: null
    },
    {
      code: 'Q6',
      label: '¿Tienes una vida laboral e informe de bases de cotización actualizado del INSS?',
      isAccountField: false,
      isOpportunityField: false,
      answer: null
    },
    {
      code: 'Q7',
      label: '¿Qué dudas principales tiene el cliente? ¿Qué pretendes solucionar con la contratación del servicio?',
      isAccountField: false,
      isOpportunityField: true,
      apiName: 'Motivo_Contrataci_n__c',
      answer: null
    },
    {
      code: 'Q8',
      label: '¿Qué país/países?',
      isAccountField: false,
      isOpportunityField: true,
      apiName: 'Working_Countries__c',
      answer: null
    },
    {
      code: 'Q9',
      label: '¿Has cotizado en el extranjero?',
      isAccountField: false,
      isOpportunityField: false,
      answer: null
    }
  ];

  get inPersonAvailable() {
    if (
      this.account.data &&
      (this.account.data.fields.Province__pc.value === '28' || this.account.data.fields.Province__pc.value === '08')
    ) {
      return true;
    }

    return false;
  }

  connectedCallback() {
    loadStyle(this, style)
      .then()
      .catch((error) => {
        console.error(error);
      });

    fetch(config + "/opportunityWizardJubilacion.json")
      .then((response) => response.json())
      .then((data) => {
        this.plans = data.plans;
      })
      .catch((error) => {
        console.error(error);
      });
  }

  @api
  next() {
    if (this.currentPage === 1) {
      this.dispatchEvent(
        new CustomEvent('buttonupdate', {
          detail: [
            {
              action: 'next',
              isVisible: false
            },
            {
              action: 'save',
              isVisible: true
            },
            {
              action: 'pay',
              isVisible: true
            }
          ]
        })
      );

      this.dispatchEvent(new CustomEvent('stoploading'));
    }

    if (this.currentPage === 2) {
      this.save();
      this.dispatchEvent(new CustomEvent('startloading'));
      return;
    }

    this.currentPage = this.currentPage + 1;
    this.setPageState();
  }

  @api
  async save() {
    var fields = {};

    [...this.template.querySelectorAll('lightning-input-field')].forEach((field) => {
      fields[field.fieldName] = field.value;
    });

    fields.AccountId = this.accountId;
    fields.StageName = 'Negotiating';
    fields.Source__c = '03';
    fields.Name = 'Opp Jubilación ';
    fields.BuyerPersona__c = '07';
    fields.InPersonBooking__c = this.refs.appointment && this.refs.appointment.checked;

    if (this.recTypes.data && Object.hasOwn(this.recTypes.data, 'Direct')) {
      fields.RecordTypeId = this.recTypes.data.Direct.Id;
    }

    let qualification = [];

    this.questions.forEach((q) => {
      if (!q.isOpportunityField && !q.isAccountField) {
        qualification.push(q);
      }
    });

    fields.Qualification__c = JSON.stringify(qualification);

    let d = new Date();
    let utc = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
    utc.setUTCDate(utc.getUTCDate() + 7);
    fields.CloseDate = utc.toISOString().split('T')[0];

    this.template.querySelector('lightning-record-edit-form').submit(fields);
  }

  @wire(getRecord, { recordId: '$accountId', fields: ['Account.Province__pc'] })
  account;

  @wire(recordTypes)
  recTypes;

  async handleSuccess(event) {
    this.opportunityId = event.detail.id;

    try {
      let itemId = await createRecord({
        apiName: 'OpportunityLineItem',
        fields: {
          OpportunityId: event.detail.id,
          PricebookEntryId: this.selectedPrice.pricebookEntryId,
          Quantity: 1,
          UnitPrice: this.selectedPrice.price
        }
      });
      console.log(itemId);
    } catch (error) {
      console.error(error);
    }

    switch (this.action) {
      case 'pay':
        let url = await calendlyUrl({
          opportunityId: event.detail.id
        });
        window.open(url, '_blank');
        this.dispatchEvent(
          new CustomEvent('recordcreated', {
            detail: {
              recordId: event.detail.id,
              doRedirect: true
            }
          })
        );
        break;

      case 'save':
        sendMail({ opportunityId: this.opportunityId });
        this.dispatchEvent(
          new CustomEvent('recordcreated', {
            detail: {
              recordId: event.detail.id,
              doRedirect: true
            }
          })
        );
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

  handleClick(event) {
    var buttons = [...this.template.querySelectorAll("lightning-button[data-name='plan']")];

    buttons.forEach((button) => {
      button.variant = 'neutral';
      button.label = 'Seleccionar';
    });

    event.currentTarget.variant = 'brand';
    event.currentTarget.label = 'Seleccionado';

    this.selectedPrice = event.currentTarget.dataset;

    this.dispatchEvent(
      new CustomEvent('preventnext', {
        detail: false
      })
    );
  }

  async handleChange(event) {
    let row = event.currentTarget.dataset.row;
    this.questions[row].answer = event.currentTarget.value;
  }

  setPageState() {
    [...this.template.querySelectorAll('div[data-page]')].forEach((page) => {
      page.classList.add('slds-hide');
    });

    this.template.querySelector('div[data-page="' + this.currentPage + '"]').classList.remove('slds-hide');
  }
}