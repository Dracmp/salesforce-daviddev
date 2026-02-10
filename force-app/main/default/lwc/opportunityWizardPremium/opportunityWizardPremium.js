/* eslint-disable no-case-declarations */
import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { createRecord } from 'lightning/uiRecordApi';
import { loadStyle } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import checkout from '@salesforce/apex/StripeApiService.getCheckoutSession';
import sendMail from '@salesforce/apex/OpportunityWizardService.sendPaymentMail';
import style from '@salesforce/resourceUrl/OpportunityWizardPremiumStyle';
import recordTypes from '@salesforce/apex/ExternalFormService.getOpportunityRecordTypes';
import config from '@salesforce/resourceUrl/OpportunityWizardConfig';

export default class OpportunityWizardPremium extends LightningElement {
  currentPage = 1;
  @api accountId;
  @api action;
  selectedPrice;
  opportunityId;
  discount;
  account = {};
  _plans = [];

  connectedCallback() {
    loadStyle(this, style)
      .then()
      .catch((error) => {
        console.error(error);
      });

    fetch(config + "/opportunityWizardPremium.json")
      .then((response) => response.json())
      .then((data) => {
        this._plans = data.plans;
      })
      .catch((error) => {
        console.error(error);
      });
  }

  get plans() {
    return this._plans.map((plan) => {
      let _plan = JSON.parse(JSON.stringify(plan));

      _plan.prices.forEach((price) => {
        switch (this.discount) {
          case 'sf10':
            price.monthlyAmount = Number(Math.round(0.9 * price.monthlyAmount + 'e+2') + 'e-2');
            price.yearlyAmount = Number(Math.round(0.9 * price.yearlyAmount + 'e+2') + 'e-2');
            break;
          case '15sf':
            price.monthlyAmount = Number(Math.round(0.85 * price.monthlyAmount + 'e+2') + 'e-2');
            price.yearlyAmount = Number(Math.round(0.85 * price.yearlyAmount + 'e+2') + 'e-2');
            break;
          default:
            break;
        }

        let index = 0;

        price.perks.forEach((perk) => {
          perk.index = index;
          index++;
        });
      });

      return _plan;
    });
  }

  get interestOptions() {
    return [
      { label: 'Sí', value: '01' },
      { label: 'No', value: '02' },
      { label: 'Ya tiene una IP', value: '03' }
    ];
  }

  @api
  async save() {
    var fields = {};

    [...this.template.querySelectorAll('lightning-input-field')].forEach((field) => {
      fields[field.fieldName] = field.value;
    });

    fields.AccountId = this.accountId;
    fields.StageName = 'Negotiating';
    fields.Source__c = '08';
    fields.Type = 'Premium';
    fields.Name = 'Opp Premium ';
    fields.BuyerPersona__c = null;

    if (this.recTypes.data && Object.hasOwn(this.recTypes.data, 'Direct')) {
      fields.RecordTypeId = this.recTypes.data.Direct.Id;
    }

    let d = new Date();
    let utc = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
    utc.setUTCDate(utc.getUTCDate() + 7);
    fields.CloseDate = utc.toISOString().split('T')[0];

    this.template.querySelector('lightning-record-edit-form').submit(fields);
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
    }

    this.save();
  }

  @wire(getRecord, { recordId: '$accountId', fields: ['Account.Id', 'Account.PersonEmail', 'Account.StripeId__pc'] })
  wiredAccount({ error, data }) {
    if (data) {
      let fields = {};

      Object.entries(data.fields).forEach(([key, value]) => {
        fields[key] = value.value;
      });

      this.account = fields;
    }
  }

  @wire(recordTypes)
  recTypes;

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

  handleChange(event) {
    let textQuestion = this.template.querySelector("lightning-layout-item[data-name='textQuestion']");
    switch (event.currentTarget.dataset.name) {
      case 'question':
        if (!textQuestion) {
          return;
        }
        if (event.currentTarget.checked) {
          textQuestion.classList.remove('slds-hide');
        } else {
          textQuestion.classList.add('slds-hide');
        }
        break;
      default:
        break;
    }
  }

  handleDiscountChange(event) {
    this.discount = event.currentTarget.value;
  }

  async handleSuccess(event) {
    this.opportunityId = event.detail.id;

    if (this.currentPage === 1) {
      let totalPrice = 0;

      switch (this.selectedPrice.billingCycle) {
        case 'm':
          totalPrice = this.selectedPrice.monthlyAmount;
          break;
        case 'y':
          totalPrice = this.selectedPrice.yearlyAmount;
          break;
        default:
          break;
      }

      await createRecord({
        apiName: 'OpportunityLineItem',
        fields: {
          OpportunityId: event.detail.id,
          PricebookEntryId: this.selectedPrice.pricebookEntryId,
          Quantity: 1,
          UnitPrice: totalPrice
        }
      });

      this.dispatchEvent(
        new CustomEvent('recordcreated', {
          detail: {
            recordId: event.detail.id,
            doRedirect: false
          }
        })
      );

      this.currentPage = this.currentPage + 1;
      this.setPageState();
      return;
    }

    if (this.currentPage === 2) {
      switch (this.action) {
        case 'pay':
          let cs = await checkout({
            a: this.account,
            priceId: this.selectedPrice.stripeId,
            opportunityId: event.detail.id,
            coupon: event?.detail?.fields?.Discount__c?.value
          });

          this.dispatchEvent(
            new CustomEvent('recordcreated', {
              detail: {
                recordId: event.detail.id,
                doRedirect: true
              }
            })
          );

          window.open(cs.url, '_blank');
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
  }

  setPageState() {
    [...this.template.querySelectorAll('div[data-page]')].forEach((page) => {
      page.classList.add('slds-hide');
    });

    this.template.querySelector('div[data-page="' + this.currentPage + '"]').classList.remove('slds-hide');
  }

  handleError(error) {
    console.error(error);
  }

  handleLoad() {}
}