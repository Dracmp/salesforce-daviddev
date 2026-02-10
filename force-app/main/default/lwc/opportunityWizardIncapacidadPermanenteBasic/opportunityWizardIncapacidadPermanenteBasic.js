import { LightningElement, api, wire, track } from 'lwc';
import { createRecord, getRecord, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import addWorkingDays from '@salesforce/apex/ExternalFormService.addWorkingDays';
import recordTypes from '@salesforce/apex/ExternalFormService.getOpportunityRecordTypes';
import saveTask from '@salesforce/apex/OpportunityWizardService.upsertTask';
import getOwner from '@salesforce/apex/OpportunityWizardService.getG1Owner';

export default class OpportunityWizardIncapacidadPermanenteBasic extends LightningElement {
  currentPage = 1;
  _province;
  @api buyerPersona;
  @api accountId;
  @api source;
  @api action;
  @api currentUser = {};
  workingSituation;
  opportunityOwnerId;

  @api
  get province() {
    return this._province;
  }

  set province(value) {
    this._province = value;
    this.calculateDeadline();
  }

  @api
  async save() {
    var fields = {};
    this.opportunityOwnerId = this.currentUser.id;

    [...this.template.querySelectorAll('lightning-input-field')].forEach((field) => {
      fields[field.fieldName] = field.value;
    });

    fields.BuyerPersona__c = this.buyerPersona;
    fields.AccountId = this.accountId;
    fields.StageName = 'Analysing';
    fields.Name = 'Opp IP ';

    switch (this.currentUser?.fields?.Profile?.value?.fields?.Name?.value) {
      case 'Abogado':
      case 'Abogado Premium':
        fields.Source__c = '05';
        break;
      case 'Backend Ventas':
        fields.Source__c = '06';
        this.opportunityOwnerId = await getOwner({ o: fields });
        fields.OwnerId = this.opportunityOwnerId;
        break;
      case 'G2':
      case 'Responsable Ventas':
      case 'Responsable jurídico':
        this.opportunityOwnerId = await getOwner({ o: fields });
        fields.OwnerId = this.opportunityOwnerId;
        break;

      default:
        fields.Source__c = this.source;
        break;
    }

    if (this.recTypes.data && Object.hasOwn(this.recTypes.data, 'Valoracion')) {
      fields.RecordTypeId = this.recTypes.data.Valoracion.Id;
    }

    if (Object.hasOwn(fields, 'SStype__c') || Object.hasOwn(fields, 'UsualWork__c')) {
      let accountFields = { Id: this.accountId };

      if (fields.SStype__c) {
        accountFields.R_gimen_SS__c = fields.SStype__c;
      }

      if (fields.UsualWork__c) {
        accountFields.Profession__pc = fields.UsualWork__c;
      }

      await updateRecord({
        fields: accountFields
      });
    }

    if (this.fields?.FinePlazo__c) {
      let d = new Date(this.fields.FinePlazo__c);
      let utc = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
      utc.setUTCDate(utc.getUTCDate() - 1);
      fields.CloseDate = utc.toISOString().split('T')[0];
    } else {
      let d = new Date();
      let utc = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
      utc.setUTCDate(utc.getUTCDate() + 7);
      fields.CloseDate = utc.toISOString().split('T')[0];
    }

    if (this.recTypes.data && Object.hasOwn(this.recTypes.data, 'Valoracion')) {
      fields.RecordTypeId = this.recTypes.data.Valoracion.Id;
    }

    if (!this.isBajaMedica) {
      fields.FechaBajaMedica__c = null;
    }

    this.template.querySelector('lightning-record-edit-form').submit(fields);
  }

  @api
  async calculateDeadline() {
    var fields = {};

    [...this.template.querySelectorAll('lightning-input-field')].forEach((field) => {
      fields[field.fieldName] = field.value;
    });

    if (fields?.NotificationDate__c && this._province && fields.hasOwnProperty('FinePlazo__c')) {
      [...this.template.querySelectorAll('lightning-input-field')].filter((field) => {
        return field.fieldName === 'FinePlazo__c';
      })[0].value = await addWorkingDays({
        province: this._province,
        startDate: fields.NotificationDate__c,
        daysToAdd: 30
      });
    }
  }

  @wire(getRecord, { recordId: '$accountId', fields: ['Account.Province__pc'] })
  account;

  @wire(recordTypes)
  recTypes;

  handleError(event) {
    console.error(event);
  }

  async handleSuccess(event) {
    debugger;
    switch (this.action) {
      case 'pay':
        break;
      case 'save':
        switch (this.currentUser?.fields?.Profile?.value?.fields?.Name?.value) {
          case 'G2':
            try {
              await saveTask({
                t: {
                  WhatId: event.detail.id,
                  OwnerId: event.detail.fields.OwnerId.value,
                  Subject: 'Llamar urgente a oportunidad',
                  ActivityDate: new Date().toISOString().split('T')[0]
                }
              });
            } catch (error) {
              console.error(error);
            }

            break;
          case 'Responsable jurídico':
          case 'Responsable Ventas':
            try {
              await saveTask({
                t: {
                  WhatId: event.detail.id,
                  OwnerId: event.detail.fields.OwnerId.value,
                  Subject: 'Contactar urgente a oportunidad creada por ' + this.currentUser?.fields?.Alias?.value,
                  ActivityDate: new Date().toISOString().split('T')[0]
                }
              });
            } catch (error) {
              console.error(error);
            }

            break;
          case 'Backend Ventas':
            try {
              await saveTask({
                t: {
                  WhatId: event.detail.id,
                  OwnerId: event.detail.fields.OwnerId.value,
                  Subject: 'Contactar urgente a oportunidad creada de consultas',
                  ActivityDate: new Date().toISOString().split('T')[0]
                }
              });
            } catch (error) {
              console.error(error);
            }

            break;

          default:
            break;
        }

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

  handleLoad() {}

  get buyerPersonaOptions() {
    return [
      { label: 'Antonio', value: '01' },
      { label: 'Pablo', value: '03' },
      { label: 'Manuel', value: '04' },
      { label: 'Carolina', value: '08' },
      { label: 'Montse', value: '09' },
      { label: 'Mauricio', value: '11' },
      { label: 'Encarna', value: '02' },
      { label: 'Marta', value: '05' },
      { label: 'Miguel', value: '06' },
      { label: 'Manolo', value: '07' },
      { label: 'Esther', value: '10' },
      { label: 'Alfredo', value: '16' },
      { label: 'Otro', value: '99' }
    ];
  }

  get isAntonioResto() {
    return ['01', '02', '05', '06', '07', '10', '16', '99'].includes(this.buyerPersona);
  }

  get isPablo() {
    return this.buyerPersona === '03';
  }

  get isManuel() {
    return this.buyerPersona === '04';
  }

  get isCarolina() {
    return this.buyerPersona === '08';
  }

  get isMontse() {
    return this.buyerPersona === '09';
  }

  get isMauricio() {
    return this.buyerPersona === '11';
  }

  get isBajaMedica() {
    return this.workingSituation === '01';
  }

  get messageWhenRangeOverflowWorkingYearsLastTenYears() {
    return this.opportunity.WorkedYearsLast10__c > this.opportunity.YearsWorked__c
      ? 'No puedes cotizar más años en los últimos 10 años que en total.'
      : 'El valor máximo permitido es 10.';
  }

  get maxContributionYears() {
    return (this.edad || 16) - 16;
  }

  get edad() {
    if (!this.personAccount.PersonBirthdate) {
      return 0;
    }

    let today = new Date();
    let birthDate = new Date(this.personAccount.PersonBirthdate);
    let age = today.getFullYear() - birthDate.getFullYear();
    let m = today.getMonth() - birthDate.getMonth();
    if (m < 0 || (m === 0 && today.getDate() < birthDate.getDate())) {
      age--;
    }
    return age;
  }

  get today() {
    return new Date().toISOString().split('T')[0];
  }

  get isFirstPage() {
    return this.currentPage === 1;
  }

  get isSecondPage() {
    return this.currentPage === 2;
  }

  async handleChange(event) {
    switch (event.currentTarget.dataset.name) {
      case 'persona':
        this.buyerPersona = event.currentTarget.value;
        break;
      case 'notificationDate':
        this.calculateDeadline();
        break;
      case 'workingSituation':
        this.workingSituation = event.currentTarget.value;
        break;
      default:
        break;
    }

    this.validateForm();
  }

  validateForm() {
    let result = true;

    var profiles = ['G2', 'Responsable Ventas', 'Responsable jurídico', 'Backend Ventas'];

    if (this.currentUser && profiles.includes(this.currentUser.fields.Profile.value.fields.Name.value)) {
      this.dispatchEvent(
        new CustomEvent('preventnext', {
          detail: false
        })
      );

      return;
    }

    let fields = {};

    [...this.template.querySelectorAll('lightning-input-field')].forEach((field) => {
      fields[field.fieldName] = field.value;
    });

    switch (this.buyerPersona) {
      case '01':
        result =
          !(
            fields?.DissabiltyCause__c &&
            fields?.YearsWorked__c &&
            fields?.WorkedYearsLast10__c &&
            fields?.MainDisease__c &&
            fields?.WorkingSituation__c &&
            fields?.SStype__c &&
            fields?.UsualWork__c
          ) ||
          (this.isBajaMedica && !fields?.FechaBajaMedica__c);
        break;
      case '03':
        result = !(
          fields?.DissabiltyCause__c &&
          fields?.ActualIPGrade__c &&
          fields?.MainDisease__c &&
          fields?.ImportePensionReconocido__c &&
          fields?.NotificationDate__c &&
          fields?.SStype__c &&
          fields?.UsualWork__c
        );
        break;
      case '04':
        result = !(
          fields?.UsualWork__c &&
          fields?.NotificationDate__c &&
          fields?.OriginalIP__c &&
          fields?.ActualIPGrade__c &&
          fields?.ImportePensionReconocido__c &&
          fields?.MainDisease__c
        );
        break;
      case '08':
        result =
          !(
            fields?.UsualWork__c &&
            fields?.NotificationDate__c &&
            fields?.DissabiltyCause__c &&
            fields?.YearsWorked__c &&
            fields?.WorkedYearsLast10__c &&
            fields?.MainDisease__c &&
            fields?.WorkingSituation__c &&
            fields?.SStype__c
          ) ||
          (this.isBajaMedica && !fields?.FechaBajaMedica__c);
        break;
      case '09':
        result = !(
          fields?.ActualIPGrade__c &&
          fields?.NotificationDate__c &&
          fields?.UsualWork__c &&
          fields?.ImportePensionReconocido__c &&
          fields?.DissabiltyCause__c &&
          fields?.MainDisease__c &&
          fields?.SStype__c
        );
        break;
      case '11':
        result =
          !(
            fields?.UsualWork__c &&
            fields?.SalarioBruto__c &&
            fields?.FechaAccidenteIpBp11__c &&
            fields?.DissabiltyCause__c &&
            fields?.MainDisease__c &&
            fields?.YearsWorked__c &&
            fields?.WorkedYearsLast10__c &&
            fields?.WorkingSituation__c &&
            fields?.SStype__c
          ) ||
          (this.isBajaMedica && !fields?.ContingenciaBajaBp11__c && !fields?.FechaBajaMedica__c);
        break;
      default:
        result = true;
        break;
    }

    this.dispatchEvent(
      new CustomEvent('preventnext', {
        detail: result
      })
    );
  }
}