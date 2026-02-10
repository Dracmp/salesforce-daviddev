import { LightningElement, api, track, wire } from 'lwc';
import checkEmail from '@salesforce/apex/WebCalculatorIpController.validateEmail';
import checkPhone from '@salesforce/apex/WebCalculatorIpController.validatePhone';
import findProvinces from '@salesforce/apex/WebCalculatorIpController.getProvincias';
import getValorationUrl from '@salesforce/apex/WebCalculatorIpController.getValorationUrl';
import addWorkingDays from '@salesforce/apex/FormIncapacidadPermanenteController.addWorkingDays';
import createLead from '@salesforce/apex/WebCalculatorIpController.createLeadFromWeb';
import asignLead from '@salesforce/apex/WebCalculatorIpController.asignLead';
import updateLead from '@salesforce/apex/FormIncapacidadPermanenteController.updateLead';
import createFormSubmission from '@salesforce/apex/WebCalculatorIpController.createFormSubmission'; 
import updateFormSubmission from '@salesforce/apex/WebCalculatorIpController.updateFormSubmission';
import createDiseaseLead from '@salesforce/apex/WebCalculatorIpController.createDiseaseLeadWeb';

import saveLabor from '@salesforce/apex/FormIncapacidadPermanenteController.createLabor';
import checkValoration from '@salesforce/apex/FormIncapacidadPermanenteController.checkValoration';
import checkAccount from '@salesforce/apex/FormIncapacidadPermanenteController.checkAccount';
import redirectPageLead from '@salesforce/apex/FormIncapacidadPermanenteController.redirectPageLead';
import duplicateLeads from '@salesforce/apex/WebCalculatorIpController.findDuplicateLeads';

export default class FormIncapacidadPermanente extends LightningElement {
  currentStep = 1;
  minNotificationDate;

  @track personAccount = {};
  @track opportunity = {};
  @track valoraciones = { Regimen_SS__c: [] };
  @track laboursituation = {};
  @api form = { Contingencia: null };

  @track AllOptionsRegimen = [
    { label: 'Régimen General', value: 'Régimen General' },
    { label: 'RETA', value: 'RETA' },
    { label: 'Trabajadores del Hogar', value: 'Trabajadores del Hogar' },
    { label: 'Régimen del Mar', value: 'Régimen del Mar' },
    { label: 'Funcionario - Clases Pasivas', value: 'Funcionario - Clases Pasivas' },
  ];
  @track RegimenSelectedValues = [];

  isNotWorking = false;
  diseaObj = {};
  valorationUrl;valorationId;buttonLabelWork;
  showSpinner = false;showValorationActive = false;showNoCualifica = false;  
  
  @wire(findProvinces, {})
  provinces;

  handleChangeStep(event) {
    this.currentStep = event.detail.newStep;
  }

  handleFormActualizado(event){
    this.form = event.detail;
  }

  handleCheckboxChange(event) {
    const { value, checked } = event.target;
    if (checked) {
      if (!this.RegimenSelectedValues.includes(value)) {
        this.RegimenSelectedValues = [...this.RegimenSelectedValues, value];
      }
    } else {
      this.RegimenSelectedValues = this.RegimenSelectedValues.filter(val => val !== value);
    }
    this.valoraciones.Regimen_SS__c = this.RegimenSelectedValues.join(';');
  }   

  handleSelection(event) {
    const option = event.currentTarget.value;
    var optionChecked = this.template.querySelector("input[value='"+option+"']").checked;

    switch (option) {     
      case 'HasMedicalReports':
        this.form.HasMedicalReports = optionChecked ? true : false;         
        break;
      case 'HasLawyer':
        this.form.HasLawyer = optionChecked ? true : false;         
        break;
      case 'HasMedicalTribunalDate':
        this.form.HasMedicalTribunalDate = optionChecked ? true : false;         
        break;
      case 'HasRequestedIP':
        this.form.HasRequestedIP = optionChecked ? true : false;        
        break;     
      default:
        break;
    }
    const questionsCheckboxes = ['HasMedicalReports', 'HasRequestedIP', 'HasMedicalTribunalDate', 'HasLawyer'];

    if (questionsCheckboxes.includes(option)) {
      const checkbox = event.currentTarget;
      const label = checkbox?.previousElementSibling;
      
      if (label?.classList.contains('questions-label')) {
        label.classList.toggle('questions-selected', checkbox.checked);
      }
    }
  }  
  
  async handleClick(event) {
    let button = event.currentTarget;

    switch (button.name) {
      case 'next':
        switch (this.currentStep) {
          case 1:
            this.startLoading();

            await this.validateFields();

            if (!this.checkForm()) {
              this.stopLoading();
              return;
            }

            try {
              this.createNewFormSubmission();

              this.showValorationActive = false;
              this.valorationId = this.personAccount.Id = null;
              let accountId = await checkAccount({ record: this.personAccount });

              if (accountId) {
                this.personAccount.Id = accountId;
                this.valorationId = await checkValoration({ accountId: accountId, Type: 'IP' });

                if (this.valorationId) {
                  getValorationUrl({ valorationId: this.valorationId })
                    .then((urlResult) => {
                      if (urlResult.success) {
                        if (urlResult.status === '_Iniciada') {
                          this.valorationUrl = urlResult.url;
                        } else {
                          this.valorationUrl = `${urlResult.url}${this.valorationId}`;
                        }
                        this.showValorationActive = true;
                        this.currentStep=6;
                        this.resetForm();
                      }
                    })
                    .catch((error) => {
                      console.error('Error al llamar a getValorationUrl:', error);
                      this.error = error;
                    });
                } 
              }         

              this.minNotificationDate = await addWorkingDays({
                province: this.personAccount.Province__pc,
                startDate: new Date().toISOString().split('T')[0],
                daysToAdd: -30
              });

              if (!this.showValorationActive) { 
                duplicateLeads({ phone: this.personAccount.Phone, email: this.personAccount.PersonEmail })
                  .then((leadId) => {
                    if(leadId){
                      this.showDuplicateLead = true;
                      this.currentStep = 6;
                    }else{
                      this.createNewLead();
                      this.currentStep = 4;
                    }                       
                  })
                  .catch((error) => {
                    console.error('Error al llamar a duplicateLeads:', error);
                  });                                     
              }

              this.stopLoading();
            } catch (error) {
              console.log(error);
              this.stopLoading();
            }
            return;
          case 4:
          case 41:
            this.startLoading();

            this.form.Rating = 'Warm';
            this.form.CurrentStep__c = this.currentStep = 3;
            this.form.CompletedSteps__c = 2; 
            this.updateFieldsLead('disease');  

            this.stopLoading();
            return;
          case 3:
            this.startLoading();

            if (!this.checkForm()) {
              this.stopLoading();
              return;
            }

            try {
              if (this.opportunity?.NotificationDate__c) {
                this.form.FechaNotificacion = this.opportunity.NotificationDate__c;
                this.form.Plazo = this.opportunity.FinePlazo__c = await addWorkingDays({
                  province: this.personAccount.Province__pc,
                  startDate: this.opportunity.NotificationDate__c,
                  daysToAdd: 30
                });
              }             
            } catch (error) {
              console.log(error);
            }

            if(this.opportunity?.ActualIPGrade__c) this.form.ActualIPGrade = this.opportunity.ActualIPGrade__c;
            if(this.opportunity?.OriginalIP__c) this.form.OriginalIPGrade = this.opportunity.OriginalIP__c;
            this.form.Profession = this.personAccount.Profession__pc;
            this.form.AnyosCotizados = this.opportunity.YearsWorked__c;
            this.form.AnyosCotizadosUltimosDiez = this.opportunity.WorkedYearsLast10__c;
            this.form.RegimenCotizado = this.valoraciones.Regimen_SS__c == '' ? 'Régimen General' : this.valoraciones.Regimen_SS__c;

            switch (this.personAccount.WorkSituation__pc) {
              case '01':
                this.laboursituation.Type__c = this.valoraciones.LaboralSituation__c = this.form.SituacionLaboral = 'Baja médica';
                this.form.SituacionLaboral = 'Baja Médica';
                this.form.FechaBajaMedica = this.laboursituation.InitialDate__c != null ? this.laboursituation.InitialDate__c : this.form.FechaNotificacion;
                let date = this.laboursituation.InitialDate__c != null ? new Date(this.laboursituation.InitialDate__c) : new Date(this.form.FechaNotificacion);
                date.setDate(date.getDate() + 545);
                this.laboursituation.ProbablyDate__c = date;
                break;
              case '02':
                this.laboursituation.Type__c = this.valoraciones.LaboralSituation__c =  this.form.SituacionLaboral = 'Alta';
                break;
              case '03':
                this.laboursituation.Type__c = this.form.SituacionLaboral = 'Desempleo';
                this.valoraciones.LaboralSituation__c = 'Paro';
                break;
              default:
                break;
            }

            const today = new Date();
            const formattedDate = today.toLocaleDateString('es-ES');

            if ((this.laboursituation.Type__c === undefined) || (this.laboursituation.Type__c === null)) {
                this.laboursituation.Name = 'Pensionista - ' + formattedDate;
                this.laboursituation.Type__c = this.valoraciones.LaboralSituation__c = this.form.SituacionLaboral = 'Pensionista';
            } else {
              if(this.laboursituation.InitialDate__c != null){
                let initialDate = new Date(this.laboursituation.InitialDate__c);
                this.laboursituation.Name = this.laboursituation.Type__c + ' - ' + initialDate.getDate() + '/' + (initialDate.getMonth() + 1) + '/' + initialDate.getFullYear();
              }else{
                let fechaNotificacion = new Date(this.form.FechaNotificacion);
                this.laboursituation.Name = this.form.FechaNotificacion != null ? this.laboursituation.Type__c + ' - ' + fechaNotificacion.getDate() + '/' + (fechaNotificacion.getMonth() + 1) + '/' + fechaNotificacion.getFullYear() : this.laboursituation.Type__c + ' - ' + formattedDate;
              }
            }
            this.form.Rating = 'Hot';
            this.form.CurrentStep__c = 4;           
            this.form.CompletedSteps__c = 3;
            this.updateFieldsLead('labor');  
            this.currentStep = 5; 
            this.renderKillerQuestions();
            this.stopLoading();
            return;
        } 
      default:
        break;
    }    
  }

  renderKillerQuestions(){
    this.showTieneInformes = this.showHaSolicitado = this.showTieneFecha = true;
    switch (this.opportunity.BuyerPersona__c) {
      case 'persona_4':
        this.showTieneInformes = this.showHaSolicitado = this.showTieneFecha = false;
        this.form.HasMedicalReports = true;
        break;
      case 'persona_9':
        this.showTieneInformes = this.showHaSolicitado = this.showTieneFecha = false;
        this.form.HasMedicalReports = true;
        break;
      case 'persona_8':
        this.showHaSolicitado = this.showTieneFecha = false;
        break;
      default:
        break;
    }
  }
  
  handleChange(event) {
    let inputDataset = event.currentTarget.dataset;

    if (Object.hasOwn(inputDataset, 'opportunityFieldName')) {
      this.opportunity[inputDataset.opportunityFieldName] = event.currentTarget.value;
    }

    if (Object.hasOwn(inputDataset, 'accountFieldName')) {
      this.personAccount[inputDataset.accountFieldName] = event.currentTarget.value;
    }

    if (Object.hasOwn(inputDataset, 'laboursituationFieldName')) {
      this.laboursituation[inputDataset.laboursituationFieldName] = event.currentTarget.value;
    }

    if (inputDataset.accountFieldName === 'PersonEmail' && this.personAccount[inputDataset.accountFieldName]) {
      this.personAccount.PersonEmail = this.personAccount.PersonEmail.toLowerCase();
      let emailField = this.template.querySelector('lightning-input[data-account-field-name="PersonEmail"]');
      emailField.setCustomValidity('');
      emailField.reportValidity();
    }

    if (inputDataset.accountFieldName === 'Phone' && this.personAccount[inputDataset.accountFieldName]) {
      let phoneField = this.template.querySelector('lightning-input[data-account-field-name="Phone"]');
      phoneField.setCustomValidity('');
      phoneField.reportValidity();
    }

    if (inputDataset.opportunityFieldName === 'WorkingSituation__c' && event.currentTarget.value !== '01') {
      this.opportunity.ContingenciaBajaBp11__c = null;
    }

    if (inputDataset.opportunityFieldName === 'WorkingSituation__c') {
      if (event.currentTarget.value !== '02') {
        if (event.currentTarget.value == '01') {
          this.buttonLabelWork = 'Fecha de inicio Baja';
        } else {
          this.buttonLabelWork = 'Fecha de inicio Paro';
        }
        this.isNotWorking = true;
      } else {
        this.isNotWorking = false;
      }
    }

    this.valoraciones.Profession__c = this.personAccount.Profession__pc;
    this.valoraciones.OwnerId = this.opportunity.OwnerId;
    if (event.target.tagName === 'LIGHTNING-DUAL-LISTBOX') {
      this.valoraciones.Regimen_SS__c = event.detail.value;  
    }
  }

  handleButtonGroupChange(event) {
    let inputName = event.currentTarget.name;
    this.opportunity.TieneIpReconocida__c = inputName;
    let buttons = this.template.querySelectorAll('.slds-button-group button.slds-button');

    switch (inputName) {
      case '0':
        this.opportunity.ActualIPGrade__c = '05';
        break;
      case '1':
        this.opportunity.OriginalIP__c = null;
        break;
      default:
        break;
    }

    [...buttons].forEach((button) => {
      button.classList.remove('slds-button_brand');
      button.classList.add('slds-button_neutral');

      if (button.name === event.currentTarget.name) {
        button.classList.add('slds-button_brand');
        button.classList.remove('slds-button_neutral');
      }
    });
  }

  createNewFormSubmission(){
    createFormSubmission({ step: 1, source: 'Formulario'})
      .then((result) => {
        if (result.success){
          this.form.Id = result.Id;
        }      
      })
      .catch((error) => {
          console.error('Error createFormSubmission: ', error);
      });   
  }

  createNewLead(){
    this.form.Nombre = this.personAccount.FirstName;
    this.form.Apellidos = this.personAccount.LastName;
    this.form.Email = this.personAccount.PersonEmail;
    this.form.Phone = this.personAccount.Phone;
    this.form.Provincia = this.personAccount.Province__pc;
    this.form.BuyerPersona = this.opportunity.BuyerPersona__c;
    this.form.FechaNacimiento = this.personAccount.PersonBirthdate;
    this.form.Segmento = 'NoAnswer';
    this.form.Rating = 'Cold';
    this.form.Source = 'Form';

    createLead({ formWeb: JSON.stringify(this.form), source: 'Form'})
      .then((result) => {
        if (result.success){  
          asignLead({ leadId: result.leadId });
          this.form.leadId = this.form.Lead__c = result.leadId;
          this.form.CurrentStep__c = 2;this.form.CompletedSteps__c = 1;
          updateFormSubmission({ fs: this.form });
        }      
      })
      .catch((error) => {
          console.error('Error createLead: ', error);
      }); 
  }  

  updateFieldsLead(create){    

    updateLead({ formWeb: JSON.stringify(this.form)})
      .then((result) => {
        if (result.success){  
          updateFormSubmission({ fs: this.form });
          if(create == 'cualifica'){
            if(this.form.Cualifica){
              redirectPageLead({ leadId: this.form.leadId })
                .then(result => {
                    this.showSpinner = false; 
                    window.location.href = result; 
                });              
            } else if(!this.form.Cualifica){
              this.showNoCualifica = true;
              this.currentStep=6;
              this.stopLoading();
            }
          }

          if(create == 'labor'){
            this.laboursituation.InitialDate__c = this.laboursituation.InitialDate__c != null ? this.laboursituation.InitialDate__c : this.form.FechaNotificacion;
            this.laboursituation.Lead__c = this.form.leadId;
            this.laboursituation.Active__c = true;
            saveLabor({ record: this.laboursituation });
          }

          if(create == 'disease'){ 
            createDiseaseLead({ formWeb: JSON.stringify(this.form), leadId: this.form.leadId });
          }          
        }  
      })
      .catch((error) => {
          console.error('Error updateLead: ', error);
      }); 
  }

  async resetForm() {
    this.personAccount.FirstName = null;
    this.personAccount.LastName = null;
    this.personAccount.PersonEmail = null;
    this.personAccount.Phone = null;
    this.personAccount.Province__pc = null;
    this.opportunity.BuyerPersona__c = null;
    this.opportunity.PersonBirthdate = null;
  }

  async saveAll() {
    this.startLoading();      
    this.form.CompletedSteps__c = 4;
     
    if(this.form.Intention != 'Other' && (!this.form.HasLawyer && this.form.HasMedicalReports && !this.form.HasRequestedIP && !this.form.HasMedicalTribunalDate)){
      this.form.Cualifica = true;
      this.form.Segmento = 'NoLogin'; 
    }else{
      this.form.Cualifica = false;
      this.form.Segmento = 'Answer'; 
    }

    this.updateFieldsLead('cualifica');
  }  

  async validateFields() {
    return Promise.all([
      checkEmail({ email: this.personAccount.PersonEmail }),
      checkPhone({ phone: this.personAccount.Phone })
    ]).then((result) => {
      let emailValidationResult = result[0];
      let phoneValidationResult = result[1];

      let emailField = this.template.querySelector('lightning-input[data-account-field-name="PersonEmail"]');
      let phoneField = this.template.querySelector('lightning-input[data-account-field-name="Phone"]');

      if (emailValidationResult.valid) {
        emailField.setCustomValidity('');
      } else {
        emailField.setCustomValidity('Correo electrónico inválido');
      }

      if (phoneValidationResult.valid) {
        phoneField.setCustomValidity('');
      } else {
        phoneField.setCustomValidity('Teléfono inválido');
      }

      emailField.reportValidity();
      phoneField.reportValidity();
    });
  }
  
  checkForm() {
    let inputs = this.template.querySelectorAll('lightning-input');

    return [...inputs].every((i) => {
      return i.checkValidity();
    });
  }

  startLoading() {
    this.refs.spinnerContainer.classList.remove('slds-hide');
    this.refs.bodyContainer.classList.add('slds-hide');
  }

  stopLoading() {
    this.refs.spinnerContainer.classList.add('slds-hide');
    this.refs.bodyContainer.classList.remove('slds-hide');
  }

  get computedOptions() {
    const selectedVals = this.regimenSelectedValues || [];

    return this.AllOptionsRegimen.map(opt => {
      return {
        ...opt,
        checked: selectedVals.includes(opt.value),
      };
    });
  }  

  get provinceOptions() {
    if (this.provinces.data) {
      let _provinces = Object.entries(this.provinces.data).map((entry) => {
        return {
          label: entry[1],
          value: entry[0]
        };
      });

      _provinces.sort(function (a, b) {
        if (a.value === '08') {
          return -1;
        }
        if (b.value === '08') {
          return 1;
        }
        if (a.value === '28') {
          return -1;
        }
        if (b.value === '28') {
          return 1;
        }
        if (a.value === '99') {
          return 1;
        }
        if (b.value === '99') {
          return -1;
        }
        return a.label.localeCompare(b.label, "es", { ignorePunctuation: true });
      });

      return _provinces;
    }

    return [];
  }

  get isFirstPage() {
    return this.currentStep === 1;
  }

  get isSecondPage() {
    return this.currentStep === 4 || this.currentStep === 41;
  }

  get isThirdPage() {
    return this.currentStep === 3;
  }

  get isFourthPage() {
    return this.currentStep === 5;
  }

  get isBp1Antonio() {
    return this.opportunity.BuyerPersona__c === 'persona_1';
  }

  get isBp3Pablo() {
    return this.opportunity.BuyerPersona__c === 'persona_3';
  }

  get isBp4Manuel() {
    return this.opportunity.BuyerPersona__c === 'persona_4';
  }

  get isBp8Carolina() {
    return this.opportunity.BuyerPersona__c === 'persona_8';
  }

  get isBp9Montse() {
    return this.opportunity.BuyerPersona__c === 'persona_9';
  }

  get isBp11Mauricio() {
    return this.opportunity.BuyerPersona__c === 'persona_11';
  }

  get isContingenciaBaja() {
    return this.opportunity.WorkingSituation__c === '01';
  }

  get showGradoActual() {
    return this.opportunity?.TieneIpReconocida__c === '1';
  }

  get showGradoAnterior() {
    return this.opportunity?.TieneIpReconocida__c === '0' || this.opportunity?.TieneIpReconocida__c === '1';
  }

  get preventNext() {
    switch (this.currentStep) {
      case 1:
        return !(
          this.checkForm() &&
          this.personAccount?.FirstName &&
          this.personAccount?.LastName &&
          this.personAccount?.PersonEmail &&
          this.personAccount?.Phone &&
          this.personAccount?.Province__pc &&
          this.opportunity?.BuyerPersona__c &&
          this.personAccount?.PersonBirthdate
        );
      case 4:
        return !(
          this.form.Contingencia && 
          this.form.mainDiseaseId
        );   
      case 41:
        return !(         
          this.form.HowAffectsAtWork
        ); 
      case 3:
        if (this.isBp1Antonio) {
          return !(
            this.checkForm() &&
            this.personAccount.Profession__pc &&
            this.opportunity.YearsWorked__c &&
            this.opportunity.WorkedYearsLast10__c &&
            this.personAccount.WorkSituation__pc &&
            this.valoraciones.Regimen_SS__c
          );
        }
        if (this.isBp3Pablo) {
          return !(
            this.checkForm() &&
            this.opportunity.IPConcessionDate__c &&
            this.opportunity.ActualIPGrade__c &&
            this.valoraciones.Regimen_SS__c
          );
        }
        if (this.isBp4Manuel) {
          return !(
            this.checkForm() &&
            this.opportunity.NotificationDate__c &&
            this.personAccount.Profession__pc &&
            this.opportunity.TieneIpReconocida__c &&
            (this.opportunity.ActualIPGrade__c || this.opportunity.OriginalIP__c) &&
            this.valoraciones.Regimen_SS__c
          );
        }
        if (this.isBp8Carolina) {
          return !(
            this.checkForm() &&
            this.personAccount.Profession__pc &&
            this.opportunity.NotificationDate__c &&
            this.opportunity.YearsWorked__c &&
            this.opportunity.WorkedYearsLast10__c &&
            this.opportunity.WorkingSituation__c &&
            this.valoraciones.Regimen_SS__c
          );
        }
        if (this.isBp9Montse) {
          return !(
            this.checkForm() &&
            this.personAccount.Profession__pc &&
            this.opportunity.NotificationDate__c &&
            this.opportunity.ActualIPGrade__c
          );
        }
        if (this.isBp11Mauricio) {
          return !(
            this.checkForm() &&
            this.personAccount.Profession__pc &&
            this.opportunity.FechaAccidenteIpBp11__c &&
            (
              this.opportunity.WorkingSituation__c === '02' ||
              this.opportunity.WorkingSituation__c === '03' ||
              (
                this.opportunity.WorkingSituation__c === '01' &&
                this.opportunity.ContingenciaBajaBp11__c
              )
            ) &&
            this.valoraciones.Regimen_SS__c
          );
        }
        return null;
      default:
        return false;
    }
  }

  get buyerPersonaOptions() {
    return [
      { label: 'Quiero solicitar la incapacidad', value: 'persona_1' },
      { label: 'Me ha denegado la incapacidad', value: 'persona_8' },
      { label: 'Quiero un grado superior', value: 'persona_3' },
      { label: 'Me han quitado o rebajado la incapacidad', value: 'persona_4' },
      { label: 'Me han reconocido la incapacidad y no estoy de acuerdo con el grado', value: 'persona_9' },
      { label: 'He sufrido un accidente y quiero información', value: 'persona_11' }
    ];
  }

  get workSituationOptions() {
    return [
      { label: 'Baja médica', value: '01' },
      { label: 'Cobrando el paro', value: '03' },
      { label: 'Alta', value: '02' }
    ];
  }

  get contingenciaBajaOptions() {
    return [
      { label: 'Baja médica por accidente de trabajo', value: '01' },
      { label: 'Baja médica por accidente NO laboral', value: '02' },
      { label: 'Baja médica por enfermedad común', value: '03' }
    ];
  }

  get ipGradeOptions() {
    return [
      { label: 'Total', value: '01' },
      { label: 'Total Cualificada', value: '02' },
      { label: 'Absoluta', value: '03' },
      { label: 'Gran Invalidez', value: '04' },
      { label: 'Ninguno', value: '05' }
    ];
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

  get minBirthdate() {
    var d = new Date();
    d.setFullYear(d.getFullYear() - 67);
    return d.toISOString().split('T')[0];
  }

  get maxBirthdate() {
    var d = new Date();
    d.setFullYear(d.getFullYear() - 16);
    return d.toISOString().split('T')[0];
  }

  get showLeadScoringYearsCotizados() {
    return this.edad >= 16;
  }

  get maxContributionYears() {
    return (this.edad || 16) - 16;
  }

  get messageWhenRangeOverflowWorkingYears() {
    return 'No puedes cotizar más de ' + this.maxContributionYears + ' años.';
  }

  get maxWorkingYearsLastTenYears() {
    return Math.min(this.opportunity.YearsWorked__c || 0, 10);
  }

  get messageWhenRangeOverflowWorkingYearsLastTenYears() {
    return this.opportunity.WorkedYearsLast10__c > this.opportunity.YearsWorked__c
      ? 'No puedes cotizar más años en los últimos 10 años que en total.'
      : 'El valor máximo permitido es 10.';
  }
}