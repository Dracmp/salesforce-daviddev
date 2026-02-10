import { LightningElement, track } from "lwc";
import createFormSubmission from '@salesforce/apex/WebCalculatorIpController.createFormSubmission';
import updateFormSubmission from '@salesforce/apex/WebCalculatorIpController.updateFormSubmission';
import updateLeadRating from '@salesforce/apex/WebCalculatorIpController.updateLeadRating';
import updateLeadQuestions from '@salesforce/apex/WebCalculatorIpController.updateLeadQuestions';
import createOpportunity from '@salesforce/apex/WebCalculatorIpController.createOpportunityAccountWeb';
import createValoration from '@salesforce/apex/WebCalculatorIpController.createValorationAccountWeb';
import relOpportunity from '@salesforce/apex/WebCalculatorIpController.relationOpportunityValorationAccountWeb';
import createDisease from '@salesforce/apex/WebCalculatorIpController.createDiseaseWeb';
import createLabor from '@salesforce/apex/WebCalculatorIpController.createLaborWeb';
import createLead from '@salesforce/apex/WebCalculatorIpController.createLeadFromWeb';
import asignLead from '@salesforce/apex/WebCalculatorIpController.asignLead';
import createDiseaseLead from '@salesforce/apex/WebCalculatorIpController.createDiseaseLeadWeb';
import createLaborLead from '@salesforce/apex/WebCalculatorIpController.createLaborLeadWeb';
import updateAccount from '@salesforce/apex/FormIncapacidadPermanenteController.updateAccountValoration';

export default class WebCalculatorIp extends LightningElement {

  @track form = {};
  currentStep = 1;
  startProgress;endProgress;progressBarStyle; 

  showWelcome = true;preventNext = true;showNext = true;
  showRender = false;showVolver = false;showEnviar = false;showPrevias = false;
  showFormPersonalData = false;showFormLaborData = false;showFormDiseases = false;  
  newLead = false;
    
  renderedCallback() {
    this.preventNext = this.renderPreventNext();
    this.progressBarStyle = this.renderProgressBarStyle();

    setTimeout(() => {
      if(this.template.querySelector('.progress-bar > div')) this.template.querySelector('.progress-bar > div').style.width = `${this.endProgress}%`;
    }, 0);    
  }  

  renderProgressBarStyle() {
    return `width: ${this.startProgress}%;`;
  }

  handleChangeStep(event) {
    this.currentStep = event.detail.newStep;
  }

  handleFormActualizado(event){
    this.form = event.detail;
    if(this.form.inicioExpediente != null && this.currentStep == 32){
      this.form.CurrentStep__c = this.currentStep;
      this.form.CompletedSteps__c = this.currentStep-1;
      this.form.inicioExpediente = null;
      this.showNextFormByStep(this.currentStep);
      updateFormSubmission({ fs: this.form });
    } 
  }

  handleClickStart() {  
    createFormSubmission({ step: this.currentStep, source: 'Calculadora'})
    .then((result) => {
      if (result.success){
        this.form = {
          Id: result.Id
        }

        this.startProgress = 0;
        this.endProgress = 12;
        this.currentStep = 2;

        this.showWelcome = false;
        this.showRender = this.showFormPersonalData = true;
      }      
    })
    .catch((error) => {
        console.error('Error createFormSubmission: ', error);
    });    
  }
  
  handleClick(event) {
    const button = event.currentTarget.name;
    const _form = { ...this.form };

    switch (button) {
      case 'next':    
        this.showVolver = true;
        _form.CurrentStep__c = this.currentStep;
        _form.CompletedSteps__c = this.currentStep-1;
        if(this.currentStep == 2 && this.form.FechaNacimiento) _form.Edad = this.age();
        this.showNextFormByStep(this.currentStep);
        break;
      case 'back':
        _form.CurrentStep__c = this.currentStep;
        this.showBackFormByStep(this.currentStep);
        break;
      default:
        break;
    }   

    if(this.form.leadId != null) _form.Lead__c = this.form.leadId;
    this.form = _form; 
    updateFormSubmission({ fs: this.form });
  }

  showNextFormByStep(step){ 
    this.showFormPersonalData = this.showFormLaborData = this.showFormDiseases = false;           
    switch (step) {
      case 2:
        this.currentStep = 3;
        this.startProgress = 0;
        this.endProgress = 24;
        this.showFormLaborData = true;
        break;
      case 3:
      case 31:
      case 32:
      case 33:
        this.currentStep = 4;
        this.startProgress = 0;
        this.endProgress = 36;
        this.showFormDiseases = true; 
        break; 
      case 4:
      case 41:
        this.currentStep = 5;
        this.startProgress = 0;
        this.endProgress = 48;
        this.showFormLaborData = true; 
        break;  
      case 5:
        this.currentStep = 6;
        this.startProgress = 0;
        this.endProgress = 60;
        this.showFormLaborData = true;
        break;  
      case 6:
        this.currentStep = 7;
        this.startProgress = 0;
        this.endProgress = 72;
        this.showFormLaborData = true;
        break;  
      case 7:
        this.currentStep = 8;
        this.startProgress = 0;
        this.endProgress = 84;
        this.showVolver = this.showNext = false;  
        this.showFormPersonalData = this.showEnviar = true;    
        break;  
      case 8:
        this.currentStep = 9;
        this.startProgress = 0;
        this.endProgress = 96;
        this.showVolver = this.showEnviar = false;   
        if(this.form.CumpleRequisitosJuridicos && !this.form.leadId && !this.form.valorationId){
          this.createNewLead();          
        }   
        this.showFormPersonalData = true; 
        break; 
      case 9:
        this.currentStep = 10;
        this.startProgress = 0;
        this.endProgress = 100;
        this.showVolver = this.showEnviar = this.showPrevias = false;
        this.showFormPersonalData = this.showValoracion = true;       
        this.updateLeadStatus('Warm');
        break; 
      case 10:
        if(this.form.Segmento == 'ShortLeave' || this.form.Segmento == 'LongLeave' || this.form.Segmento == 'Working'){
          this.form.Cualifica = false;
        }else if(this.form.Intention != 'Other' && (!this.form.HasLawyer && this.form.HasMedicalReports && !this.form.HasRequestedIP && !this.form.HasMedicalTribunalDate)){
          this.form.Cualifica = true;
          this.form.Segmento = 'NoLogin'; 
        }else{
          this.form.Cualifica = false;
          this.form.Segmento = 'Answer'; 
        }
        this.leadQualifies();       
      default:
        break;
    }
  } 

  updateLeadStatus(status){
    updateLeadRating({ leadId: this.form.leadId, estado: status })
      .then((result) => {
        if (result.success){}      
      })
      .catch((error) => {
          console.error('Error updateLeadRating: ', error);
      }); 
  }  

  leadQualifies(){
    updateLeadQuestions({ formWeb: JSON.stringify(this.form) })
      .then((result) => {
        if(result.success){
          if(result.cualifica){
            this.showRender = false;
            window.location.href = window.location.origin + '/s/lead?Id='+this.form.leadId;                            
          }else{
            this.currentStep = 11;
            this.showVolver = this.showValoracion = false;
            this.showFormPersonalData = true;       
          }
        }      
      })
      .catch((error) => {
        console.error('Error updateLeadQuestions: ', error);
      });    
  }

  createNewOpp(){
    createOpportunity({ accountId: this.form.accountId, formWeb: JSON.stringify(this.form), source: 'Calculadora IP' })
      .then((result) => {
        if (result.success){
          this.form.oppId = result.oppId;
          this.createNewValoration();   
        }      
      })
      .catch((error) => {
          console.error('Error createOpportunity: ', error);
      }); 
  }

  createNewValoration(){
    createValoration({ oppId: this.form.oppId, formWeb: JSON.stringify(this.form), source: 'Calculadora IP' })
      .then((result) => {
        if (result.success){          
          this.valorationId = result.valorationId;
          relOpportunity({ oppId: this.form.oppId, valId: this.valorationId })
            .then((result) => {
              if(result.success){ 
                updateAccount({
                  accountId: this.form.accountId,
                  phone: this.form.Phone,
                });
                createDisease({ accountId: this.form.accountId, oppId: this.form.oppId, valId: this.valorationId, formWeb: JSON.stringify(this.form)});
                createLabor({ accountId: this.form.accountId, valId: this.valorationId, formWeb: JSON.stringify(this.form)});                
                this.form.valorationId = this.valorationId;               
              }      
            })
            .catch((error) => {
                console.error('Error relOpportunity: ', error);
            });
        }      
      })
      .catch((error) => {
          console.error('Error createValoration: ', error);
      }); 
  }

  createNewLead(){
    createLead({ formWeb: JSON.stringify(this.form), source: 'Calculadora IP'})
      .then((result) => {
        if (result.success){
          asignLead({ leadId: result.leadId });
          createDiseaseLead({ formWeb: JSON.stringify(this.form), leadId: result.leadId });                
          createLaborLead({ formWeb: JSON.stringify(this.form), leadId: result.leadId });
          this.form.leadId = result.leadId;
          this.showPrevias = this.newLead = true;   
        }      
      })
      .catch((error) => {
          console.error('Error createLead: ', error);
      }); 
  }

  showBackFormByStep(step){
    this.showRender = true;
    this.showFormPersonalData = this.showFormLaborData = this.showFormDiseases = this.showWelcome = this.showVolver = false;     
    switch (step) {      
      case 3:   
        this.startProgress = 0;
        this.endProgress = 12;
        this.currentStep = 2;
        this.showFormPersonalData = true;
        break;
      case 31:  
      case 32: 
      case 4:
        this.startProgress = 0;
        this.endProgress = 24;
        this.currentStep = 3;
        this.showVolver = this.showFormLaborData = true;
        break; 
      case 33:
        this.startProgress = 0;
        this.endProgress = 24;
        this.currentStep = 32;
        this.showVolver = this.showFormLaborData = true;
        break; 
      case 41: 
      case 5: 
        this.startProgress = 0;
        this.endProgress = 36;
        this.currentStep = 4;
        this.showQuestionDisease = false;
        this.showVolver = this.showFormDiseases = this.showReasonDisease = true;        
        break;  
      case 6:
        this.startProgress = 0;
        this.endProgress = 48;
        this.currentStep = 5;
        this.showVolver = this.showFormLaborData = true;
        break;  
      case 7:
        this.startProgress = 0;
        this.endProgress = 72;
        this.currentStep = 6;
        this.showVolver = this.showFormLaborData = true;
        break; 
      default:
        break;
      }
  }

  renderPreventNext() {  
    switch (this.currentStep) {      
      case 2:
        return !(
          this.form.FechaNacimiento &&
          this.form.Provincia &&
          new Date(this.form.FechaNacimiento) <= new Date(this.maxBirthdate)
        );   
      case 3:
      case 31:
      case 32:
      case 33:
        return !(          
          (
          (this.form.denegadoIncapacidad && this.form.FechaNotificacion && new Date(this.form.FechaNotificacion) <= new Date()) || 
          (this.form.ipReconocida && this.form.FechaNotificacion && new Date(this.form.FechaNotificacion) <= new Date() && this.form.ActualIPGrade) || 
          (this.form.rebajadoIP && this.form.FechaNotificacion && new Date(this.form.FechaNotificacion) <= new Date() && this.form.ActualIPGrade && this.form.OriginalIPGrade) || 
          this.form.inicioExpediente
          ) || 
          (
          (!this.form.gradoIncapacidad && (this.form.Accidente == 'No' || (this.form.Accidente == 'Sí' && this.form.FechaAccidente && new Date(this.form.FechaAccidente) <= new Date()))) || 
          (this.form.gradoIncapacidad && this.form.FechaNotificacion && new Date(this.form.FechaNotificacion) <= new Date() && this.form.ActualIPGrade)
          )          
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
      case 5:
        return !(
          this.form.Profession && 
          this.form.RegimenCotizado
        );  
      case 6:
        return !(
          this.form.AnyosCotizados && 
          this.form.AnyosCotizadosUltimosDiez &&
          ((this.form.SalarioBrutoUtimoAnyo && this.form.SalarioBrutoUtimoAnyo>16539)
          || (this.form.SalarioBrutoUltimosAnyos && (this.form.BaseReguladora*14)>16539) )
        ); 
      case 7:
        return !(
          (this.form.SituacionLaboral == '01' && this.form.FechaBajaMedica && new Date(this.form.FechaBajaMedica) <= new Date() ) ||
          (this.form.SituacionLaboral == '03' && this.form.Fecha_Paro && new Date(this.form.Fecha_Paro) <= new Date() ) ||
          this.form.SituacionLaboral == '02'
        ); 
      case 8: 
        return !(this.form.Nombre && 
          this.form.Apellidos && 
          this.form.Email &&
          this.form.Phone
        );
      case 9:
        return !(this.newLead);
      default:       
        return true;
    }
  }  
  
  age() {
    const today = new Date();
    let age = today.getFullYear() - new Date(this.form.FechaNacimiento).getFullYear();
    let m = today.getMonth() - new Date(this.form.FechaNacimiento).getMonth();
    if (m < 0 || (m === 0 && today.getDate() < new Date(this.form.FechaNacimiento).getDate())) {
      age--;
    }
    return age;   
  }

  get maxBirthdate() {
    const d = new Date();
    d.setFullYear(d.getFullYear() - 16);
    return d.toISOString().split('T')[0];
  }
}