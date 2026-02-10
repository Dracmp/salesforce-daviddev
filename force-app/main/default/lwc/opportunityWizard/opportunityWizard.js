import LightningModal from 'lightning/modal';
import { api, track, wire } from 'lwc';
import { createLog } from 'c/loggingUtils';
import { createRecord, updateRecord, getRecord } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import Id from '@salesforce/user/Id';
import encode from '@salesforce/apex/OpportunityWizardService.base64EncodeString';

export default class OpportunityWizard extends NavigationMixin(LightningModal) {
  @api recordId;
  birthdate;
  service;
  province;
  dni;
  source = '03';
  noteId;
  notes;
  currentUser = {};
  @track _preventNext = {
    account: true,
    opportunity: false
  };
  allowBlanksProfiles = ['Responsable Ventas', 'Responsable jurídico', 'Backend Ventas'];

  @api
  get isInPerson() {
    return this.source === '04';
  }

  set isInPerson(value) {
    this.source = value ? '04' : '03';
  }

  get age() {
    if (!this.birthdate) {
      return 0;
    }

    let today = new Date();
    let _birthdate = new Date(this.birthdate);
    let age = today.getFullYear() - _birthdate.getFullYear();
    let m = today.getMonth() - _birthdate.getMonth();
    if (m < 0 || (m === 0 && today.getDate() < _birthdate.getDate())) {
      age--;
    }
    return age;
  }

  get serviceOptions() {
    return [
      { label: 'IP', value: '01' },
      { label: 'Premium', value: '02' },
      { label: 'RO', value: '03' },
      { label: 'Compatibilidad', value: '04' },
      { label: 'Complemento Paternidad', value: '05' },
      { label: 'Jubilación', value: '06' },
      { label: 'CP', value: '07' },
      { label: 'Despido', value: '08' },
      { label: 'Discapacidad', value: '09' },
      { label: 'Alta médica', value: '10' },
      { label: 'Seguro de vida', value: '11' }
    ];
  }

  get isIp() {
    return this.service === '01';
  }

  get isPremium() {
    return this.service === '02';
  }

  get isRevisionOficio() {
    return this.service === '03';
  }

  get isCompatibilidad() {
    return this.service === '04';
  }

  get isComplementoPaternidad() {
    return this.service === '05';
  }

  get isJubilacion() {
    return this.service === '06';
  }

  get isConsultoriaPrivada() {
    return this.service === '07';
  }

  get isDespido() {
    return this.service === '08';
  }

  get isDiscapacidad() {
    return this.service === '09';
  }

  get isAltaMedica() {
    return this.service === '10';
  }

  get isSeguroVida() {
    return this.service === '11';
  }

  get preventNext() {
    return this._preventNext.account || this._preventNext.opportunity;
  }

  get hasLimitedAccess() {
    var profiles = ['G2', 'Abogado', 'Abogado Premium', 'Responsable Ventas', 'Responsable jurídico', 'Backend Ventas'];

    return this.currentUser && profiles.includes(this.currentUser.fields.Profile.value.fields.Name.value);
  }

  @wire(getRecord, { recordId: Id, fields: ['User.Profile.Name', 'User.Alias'] })
  wiredUser({ error, data }) {
    if (data) {
      this.currentUser = data;
      this.validateForm();
    }

    if (error) {
      console.log(error);
    }
  }

  async saveNote(opportunityId, doRedirect) {
    this.notes = this.template.querySelector('lightning-textarea[data-name="notes"]').value;

    if (!this.notes) {
      if (doRedirect) {
        this.close();
        window.open(`/${opportunityId}`, '_self');
      }

      this.stopLoading();
      return;
    }

    let contentData = await encode({ input: this.notes });

    if (!this.noteId) {
      let note = await createRecord({
        apiName: 'ContentNote',
        fields: { Title: 'Notas de creación', Content: contentData }
      });

      this.noteId = note.id;

      await createRecord({
        apiName: 'ContentDocumentLink',
        fields: {
          LinkedEntityId: opportunityId,
          ShareType: 'I',
          ContentDocumentId: this.noteId
        }
      });

      await createRecord({
        apiName: 'ContentDocumentLink',
        fields: {
          LinkedEntityId: this.recordId,
          ShareType: 'I',
          ContentDocumentId: this.noteId
        }
      });

      if (doRedirect) {
        this.close();
        window.open(`/${opportunityId}`, '_self');
      }

      this.stopLoading();

      return;
    }

    await updateRecord({
      fields: { Title: 'Nota de Componente de Llamada', Content: contentData, Id: this.noteId }
    });

    if (doRedirect) {
      this.close();
      window.open(`/${opportunityId}`, '_self');
    }
  }

  async handleSuccess(event) {}

  async handleRecordCreated(event) {
    if (event.detail.recordId) {
      this.saveNote(event.detail.recordId, event.detail.doRedirect);
    }
  }

  handleError(error) {
    console.error(error);
  }

  handleChange(event) {
    switch (event.currentTarget.dataset.name) {
      case 'service':
        this.service = event.currentTarget.value;
        break;
      case 'province':
        this.province = event.currentTarget.value;
        break;
      case 'source':
        this.isInPerson = event.currentTarget.checked;
        break;
      case 'birthdate':
        this.birthdate = event.currentTarget.value;
        break;
      case 'dni':
        this.dni = event.currentTarget.value;
        break;
      default:
        break;
    }

    this.validateForm();
  }

  handleClick(event) {
    this.startLoading();

    let dniField = this.template.querySelector('lightning-input[data-name="dni"]');

    dniField.setCustomValidity('');

    if (!this.dni) {
      if (
        this.currentUser &&
        this.allowBlanksProfiles.includes(this.currentUser.fields.Profile.value.fields.Name.value)
      ) {
        // continue
      } else {
        dniField.setCustomValidity('El DNI/NIE no puede estar vacío');
        dniField.reportValidity();
        this.stopLoading();
        return;
      }
    }

    if (this.dni && !this.dniValidation(this.dni)) {
      dniField.setCustomValidity('DNI/NIE inválido');
      dniField.reportValidity();
      this.stopLoading();
      return;
    }

    dniField.reportValidity();

    this.saveAccount();
    switch (event.currentTarget.dataset.action) {
      case 'next':
      case 'save':
        if ([...this.refs.service.classList].includes('slds-hide')) {
          switch (this.service) {
            case '01':
              if (this.hasLimitedAccess) {
                this.template.querySelector('c-opportunity-wizard-incapacidad-permanente-basic').action = 'save';
                this.template.querySelector('c-opportunity-wizard-incapacidad-permanente-basic').save();
                break;
              }
              this.template.querySelector('c-opportunity-wizard-incapacidad-permanente').next();
              break;
            case '02':
              this.template.querySelector('c-opportunity-wizard-premium').action = 'save';
              this.template.querySelector('c-opportunity-wizard-premium').next();
              break;
            case '03':
              this.template.querySelector('c-opportunity-wizard-revision-oficio').action = 'save';
              this.template.querySelector('c-opportunity-wizard-revision-oficio').save();
              break;
            case '04':
              this.template.querySelector('c-opportunity-wizard-compatibilidad').action = 'save';
              this.template.querySelector('c-opportunity-wizard-compatibilidad').save();
              break;
            case '05':
              this.template.querySelector('c-opportunity-wizard-complemento-paternidad').action = 'save';
              this.template.querySelector('c-opportunity-wizard-complemento-paternidad').save();
              break;
            case '06':
              this.template.querySelector('c-opportunity-wizard-jubilacion').action = 'save';
              this.template.querySelector('c-opportunity-wizard-jubilacion').next();
              break;
            case '07':
              this.template.querySelector('c-opportunity-wizard-consultoria-privada').action = 'save';
              this.template.querySelector('c-opportunity-wizard-consultoria-privada').save();
              break;
            case '08':
              this.template.querySelector('c-opportunity-wizard-despido').action = 'save';
              this.template.querySelector('c-opportunity-wizard-despido').save();
              break;
            case '09':
              this.template.querySelector('c-opportunity-wizard-discapacidad').action = 'save';
              this.template.querySelector('c-opportunity-wizard-discapacidad').save();
              break;
            case '10':
              this.template.querySelector('c-opportunity-wizard-alta-medica').action = 'save';
              this.template.querySelector('c-opportunity-wizard-alta-medica').save();
              break;
            case '11':
              this.template.querySelector('c-opportunity-wizard-seguro-vida').action = 'save';
              this.template.querySelector('c-opportunity-wizard-seguro-vida').save();
              break;
            default:
              break;
          }
          return;
        }

        this.refs.service.classList.add('slds-hide');

        this._preventNext.opportunity = true;

        switch (this.service) {
          case '01':
            if (this.hasLimitedAccess) {
              this.template
                .querySelector('c-opportunity-wizard-incapacidad-permanente-basic')
                .classList.remove('slds-hide');

              this.handleButtonUpdate({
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
              });

              this.stopLoading();
              break;
            }
            this.template.querySelector('c-opportunity-wizard-incapacidad-permanente').classList.remove('slds-hide');
            this.stopLoading();
            break;
          case '02':
            this.template.querySelector('c-opportunity-wizard-premium').classList.remove('slds-hide');
            this.stopLoading();
            break;
          case '03':
            this.template.querySelector('c-opportunity-wizard-revision-oficio').classList.remove('slds-hide');

            this.handleButtonUpdate({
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
            });

            this.stopLoading();
            break;
          case '04':
            this.template.querySelector('c-opportunity-wizard-compatibilidad').classList.remove('slds-hide');

            this.handleButtonUpdate({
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
            });

            this.stopLoading();
            break;
          case '05':
            this.template.querySelector('c-opportunity-wizard-complemento-paternidad').classList.remove('slds-hide');

            this.handleButtonUpdate({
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
            });

            this.stopLoading();
            break;
          case '06':
            this.template.querySelector('c-opportunity-wizard-jubilacion').classList.remove('slds-hide');
            this.stopLoading();
            break;
          case '07':
            this.template.querySelector('c-opportunity-wizard-consultoria-privada').classList.remove('slds-hide');

            this.handleButtonUpdate({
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
            });

            this.stopLoading();
            break;
          case '08':
            this.template.querySelector('c-opportunity-wizard-despido').classList.remove('slds-hide');

            this.handleButtonUpdate({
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
            });

            this.stopLoading();
            break;
          case '09':
            this.template.querySelector('c-opportunity-wizard-discapacidad').classList.remove('slds-hide');

            this.handleButtonUpdate({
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
            });

            this.stopLoading();
            break;
          case '10':
            this.template.querySelector('c-opportunity-wizard-alta-medica').classList.remove('slds-hide');

            this.handleButtonUpdate({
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
            });

            this.stopLoading();
            break;
          case '11':
            this.template.querySelector('c-opportunity-wizard-seguro-vida').classList.remove('slds-hide');

            this.handleButtonUpdate({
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
            });

            this.stopLoading();
            break;
          default:
            break;
        }
        break;
      case 'pay':
        switch (this.service) {
          case '02':
            this.template.querySelector('c-opportunity-wizard-premium').action = 'pay';
            this.template.querySelector('c-opportunity-wizard-premium').next();
            break;
          case '03':
            this.template.querySelector('c-opportunity-wizard-revision-oficio').action = 'pay';
            this.template.querySelector('c-opportunity-wizard-revision-oficio').save();
            break;
          case '04':
            this.template.querySelector('c-opportunity-wizard-compatibilidad').action = 'pay';
            this.template.querySelector('c-opportunity-wizard-compatibilidad').save();
            break;
          case '05':
            this.template.querySelector('c-opportunity-wizard-complemento-paternidad').action = 'pay';
            this.template.querySelector('c-opportunity-wizard-complemento-paternidad').save();
            break;
          case '06':
            this.template.querySelector('c-opportunity-wizard-jubilacion').action = 'pay';
            this.template.querySelector('c-opportunity-wizard-jubilacion').save();
            break;
          case '07':
            this.template.querySelector('c-opportunity-wizard-consultoria-privada').action = 'pay';
            this.template.querySelector('c-opportunity-wizard-consultoria-privada').save();
            break;
          case '08':
            this.template.querySelector('c-opportunity-wizard-despido').action = 'pay';
            this.template.querySelector('c-opportunity-wizard-despido').save();
            break;
          case '09':
            this.template.querySelector('c-opportunity-wizard-discapacidad').action = 'pay';
            this.template.querySelector('c-opportunity-wizard-discapacidad').save();
            break;
          case '10':
            this.template.querySelector('c-opportunity-wizard-alta-medica').action = 'pay';
            this.template.querySelector('c-opportunity-wizard-alta-medica').save();
            break;
          case '11':
            this.template.querySelector('c-opportunity-wizard-seguro-vida').action = 'pay';
            this.template.querySelector('c-opportunity-wizard-seguro-vida').save();
            break;
          default:
            break;
        }
        break;

      default:
        break;
    }
    console.log(event);
  }

  handleOkay(event) {
    this.close();

    window.open(`/${event.detail.recordId}`, '_self');
  }

  handleButtonUpdate(event) {
    event.detail.forEach((button) => {
      let b = this.template.querySelector('lightning-button[data-action="' + button.action + '"]');

      if (b) {
        if (button.isVisible) {
          b.classList.remove('slds-hide');
        } else {
          b.classList.add('slds-hide');
        }
      }
    });
  }

  handleLoad(event) {
    this.province = event?.detail?.records[this.recordId]?.fields?.Province__pc?.value;
    this.birthdate = event?.detail?.records[this.recordId]?.fields?.PersonBirthdate?.value;
    this.dni = event?.detail?.records[this.recordId]?.fields?.DNI__pc?.value;
  }

  handlePreventNext(event) {
    this._preventNext.opportunity = event.detail;
  }

  startLoading() {
    this.refs.spinnerContainer.classList.remove('slds-hide');
    this.refs.mainContainer.classList.add('slds-hide');
  }

  stopLoading() {
    this.refs.spinnerContainer.classList.add('slds-hide');
    this.refs.mainContainer.classList.remove('slds-hide');
  }

  handleStartLoading() {
    this.startLoading();
  }

  handleStopLoading() {
    this.stopLoading();
  }

  connectedCallback() {
    createLog({ AccountId__c: this.recordId, LightningWebComponent__c: 'OpportunityWizard', Status__c: '01' });
  }

  saveAccount() {
    var fields = {};

    [...this.template.querySelectorAll('lightning-input-field')].forEach((field) => {
      fields[field.fieldName] = field.value;
    });

    fields.DNI__pc = this.dni;

    this.template.querySelector('lightning-record-edit-form').submit(fields);
  }

  dniValidation(value) {
    var validChars = 'TRWAGMYFPDXBNJZSQVHLCKET';
    var nifRexp = /^[0-9]{8}[TRWAGMYFPDXBNJZSQVHLCKET]$/i;
    var nieRexp = /^[XYZ][0-9]{7}[TRWAGMYFPDXBNJZSQVHLCKET]$/i;
    var str = value.toString().toUpperCase();

    if (!nifRexp.test(str) && !nieRexp.test(str)) {
      return false;
    }

    let nie = str.replace(/^[X]/, '0').replace(/^[Y]/, '1').replace(/^[Z]/, '2');

    let letter = str.substr(-1);
    let charIndex = parseInt(nie.substr(0, 8), 10) % 23;

    if (validChars.charAt(charIndex) === letter) {
      return true;
    }

    return false;
  }

  validateForm() {
    var fields = {};

    [...this.template.querySelectorAll('lightning-input-field')].forEach((field) => {
      fields[field.fieldName] = field.value;
    });

    if (
      this.currentUser &&
      this.allowBlanksProfiles.includes(this.currentUser.fields.Profile.value.fields.Name.value)
    ) {
      this._preventNext.account = !(fields?.LastName && this.service);

      return;
    }

    this._preventNext.account = !(
      fields?.FirstName &&
      fields?.LastName &&
      fields?.PersonEmail &&
      fields?.Phone &&
      fields?.Province__pc &&
      fields?.PersonBirthdate &&
      this.dni &&
      this.service
    );
  }
}