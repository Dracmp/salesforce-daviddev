import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import addWorkingDays from '@salesforce/apex/ExternalFormService.addWorkingDays';
import enrollToCadence from '@salesforce/apex/ExternalFormService.enrollToCadence';
import recordTypes from '@salesforce/apex/ExternalFormService.getOpportunityRecordTypes';

export default class OpportunityWizardIncapacidadPermanente extends LightningElement {
  currentPage = 1;
  _province;
  @api buyerPersona;
  @api accountId;
  @api source;
  workingSituation;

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

    [...this.template.querySelectorAll('lightning-input-field')].forEach((field) => {
      fields[field.fieldName] = field.value;
    });

    fields.BuyerPersona__c = this.buyerPersona;
    fields.AccountId = this.accountId;
    fields.StageName = 'Analysing';
    fields.Source__c = this.source;
    fields.Name = 'Opp IP ';
    fields.Qualification__c = JSON.stringify(this.assesmentQuestions);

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
  next() {
    this.dispatchEvent(new CustomEvent('startloading'));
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
              isVisible: false
            }
          ]
        })
      );
      this.dispatchEvent(new CustomEvent('stoploading'));
    }

    if (this.currentPage === 2) {
      this.save();
      return;
    }

    this.currentPage = this.currentPage + 1;

    this.dispatchEvent(
      new CustomEvent('preventnext', {
        detail: true
      })
    );

    [...this.template.querySelectorAll('div[data-page]')].forEach((page) => {
      page.classList.add('slds-hide');
    });

    this.template.querySelector('div[data-page="' + this.currentPage + '"]').classList.remove('slds-hide');
  }

  @api
  previous() {
    this.currentPage = this.currentPage - 1;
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

  handleSuccess(event) {
    enrollToCadence({ opportunityId: event.detail.id });
    this.dispatchEvent(
      new CustomEvent('recordcreated', {
        detail: {
          recordId: event.detail.id,
          doRedirect: true
        }
      })
    );
    this.dispatchEvent(
      new ShowToastEvent({
        title: 'Operación realizada con éxito',
        message: 'Oportunidad creada correctamente',
        variant: 'success'
      })
    );
  }

  handleLoad() {}

  @track questions = {
    '01': [
      {
        code: 'Q1',
        label: '¿Has tenido bajas anteriores por la misma enfermedad u otras?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q2',
        label: '¿Tienes trabajadores a cargo?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q3',
        label: '¿Cuánto tiempo hace que te diagnosticaron de la/s enfermedad/es?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q4',
        label: '¿Qué tratamientos has hecho hasta la fecha?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q5',
        label: '¿Cuándo es la próxima visita/s con el especialista/s?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q6',
        label: '¿Tienes informes médicos de los especialistas de los últimos 6 meses?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q7',
        label: '¿Estás pendiente de alguna prueba, tratamiento o intervención quirúrgica?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q8',
        label: '¿Has iniciado anteriormente algún proceso de incapacidad permanente en vía administrativa o judicial?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q9',
        label: '¿Qué limitaciones tienes?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      }
    ],
    '03': [
      {
        code: 'Q1',
        label: '¿En qué has empeorado? ¿Qué limitaciones tienes?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q2',
        label:
          '¿Tenías reconocida la enfermedad que motiva el grado superior en la anterior resolución de incapacidad?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q3',
        label: '¿Cuándo te reconocieron la incapacidad?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q4',
        label: '¿Plazo de revisión?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q5',
        label: '¿Cuándo es la próxima visita/s con el especialista/s?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q6',
        label: '¿Tienes informes médicos de los especialistas de los últimos 6 meses?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q7',
        label: '¿Estás pendiente de alguna prueba, tratamiento o intervención quirúrgica?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q8',
        label:
          '¿Has iniciado anteriormente algún proceso de revisión de grado de la incapacidad permanente en vía administrativa o judicial?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      }
    ],
    '04': [
      {
        code: 'Q1',
        label: '¿Has empeorado, mejorado o estás igual? ¿Qué limitaciones tienes?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q2',
        label: '¿Cuándo te reconocieron la incapacidad?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q3',
        label: '¿Cuándo es la próxima visita/s con el especialista/s?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q4',
        label: '¿Tienes informes médicos de los especialistas de los últimos 6 meses?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q5',
        label: '¿Estás pendiente de alguna prueba, tratamiento o intervención quirúrgica?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q6',
        label:
          '¿Has iniciado anteriormente algún proceso de revisión de grado de la incapacidad permanente en vía administrativa o judicial?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      }
    ],
    '08': [
      {
        code: 'Q1',
        label: '¿Has tenido bajas anteriores por la misma enfermedad u otras?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q2',
        label: '¿Tienes trabajadores a cargo?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q3',
        label: '¿Cuánto tiempo hace que te diagnosticaron de la/s enfermedad/es?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q4',
        label: '¿Qué tratamientos has hecho hasta la fecha?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q5',
        label: '¿Cuándo es la próxima visita/s con el especialista/s?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q6',
        label: '¿Tienes informes médicos de los especialistas de los últimos 6 meses?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q7',
        label: '¿Estás pendiente de alguna prueba, tratamiento o intervención quirúrgica?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q8',
        label: '¿Has iniciado anteriormente algún proceso de incapacidad permanente en vía administrativa o judicial?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q9',
        label: '¿Qué limitaciones tienes?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      }
    ],
    '09': [
      {
        code: 'Q1',
        label: '¿Cuánto tiempo hace que te diagnosticaron de la/s enfermedad/es?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q2',
        label: '¿Qué tratamientos has hecho hasta la fecha?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q3',
        label: '¿Cuándo es la próxima visita/s con el especialista/s?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q4',
        label: '¿Tienes informes médicos de los especialistas de los últimos 6 meses?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q5',
        label: '¿Estás pendiente de alguna prueba, tratamiento o intervención quirúrgica?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q6',
        label: '¿Has iniciado anteriormente algún proceso de incapacidad permanente en vía administrativa o judicial?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q7',
        label: '¿Qué limitaciones tienes?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      }
    ],
    11: [
      {
        code: 'Q1',
        label: '¿Has tenido bajas anteriores por la misma enfermedad u otras?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q2',
        label: '¿Tienes trabajadores a cargo?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q3',
        label: '¿Cuánto tiempo hace que te diagnosticaron de la/s enfermedad/es?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q4',
        label: '¿Qué tratamientos has hecho hasta la fecha?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q5',
        label: '¿Cuándo es la próxima visita/s con el especialista/s?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q6',
        label: '¿Tienes informes médicos de los especialistas de los últimos 6 meses?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q7',
        label: '¿Estás pendiente de alguna prueba, tratamiento o intervención quirúrgica?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q8',
        label: '¿Has iniciado anteriormente algún proceso de incapacidad permanente en vía administrativa o judicial?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      },
      {
        code: 'Q9',
        label: '¿Qué limitaciones tienes?',
        answer: null,
        class: 'slds-show slds-p-horizontal_xx-small'
      }
    ]
  };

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

  get assesmentQuestions() {
    return this.questions[this.buyerPersona];
  }

  get isAntonioResto() {
    return ['01','02', '05', '06', '07', '10', '16', '99'].includes(this.buyerPersona);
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
      case 'question':
        let row = event.currentTarget.dataset.row;
        this.questions[this.buyerPersona][row].answer = event.currentTarget.value;
        this.validateForm();
        break;
      case 'notificationDate':
        this.calculateDeadline();
        break;
      case 'workingSituation':
        this.workingSituation = event.currentTarget.value;
        break;
      case 'ssType':
        if ((this.buyerPersona === '01' || this.buyerPersona === '08') && event.currentTarget.value) {
          this.questions[this.buyerPersona].forEach((question) => {
            if (question.code === 'Q2') {
              question.class = event.currentTarget.value.includes('02')
                ? 'slds-show slds-p-horizontal_xx-small'
                : 'slds-hide slds-p-horizontal_xx-small';
            }
          });
        }
        break;
      default:
        break;
    }

    this.validateForm();
  }

  validateForm() {
    let result = true;

    switch (this.currentPage) {
      case 1:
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

        break;
      case 2:
        result = [...this.template.querySelectorAll('.slds-show lightning-input[data-name="question"]')].some(
          (input) => {
            return !input.value;
          }
        );

        break;
      default:
        break;
    }

    this.dispatchEvent(
      new CustomEvent('preventnext', {
        detail: result
      })
    );
  }
}