import { LightningElement, wire, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference } from 'lightning/navigation';
import { getRecord } from 'lightning/uiRecordApi';
import USER_ID from '@salesforce/user/Id';
import getPicklistValues from '@salesforce/apex/Consultation131Controller.getPicklistValues';
import LightningAlert from 'lightning/alert';
import createCase from '@salesforce/apex/Consultation131Controller.createCase';
import closeConsultation from '@salesforce/apex/Consultation131Controller.closeConsultation';

const FIELDS = [
  'Case.Id',
  'Case.Status',
  'Case.First_Solution__c',
  'Case.Second_Solution__c',
  'Case.Third_Solution__c',
  'Case.Possible_Correct_Option__c',
  'Case.Consultation_131_Solution__c',
  'Case.Final_Consultation_131_Option__c'
];

export default class Consultation131LWC extends LightningElement {
  @api recordId;
  consultationObj = {};
  apiName;
  firstStep = true;
  consulta;
  solucion1;
  solucion2;
  solucion3;
  posibleSolucion;
  solucionOptions = [];
  isLoading = false;
  consultaLength = 0;
  solucion1Length = 0;
  solucion2Length = 0;
  solucion3Length = 0;

  // Step 2
  secondStep = false;
  showButtonsFinalStep = false;
  caseStatus;
  userOptionSelection;
  userSolution;
  responsibleOptionSelection;
  responsibleSolution;
  newConsulta = false;
  newConsultation;
  showRevisionActive = false;

  //Review Step
  isCalificationStep = false;
  selectedRating = 0;
  isRatingRequired = false;
  stars = [
    { id: 1, class: 'star empty' },
    { id: 2, class: 'star empty' },
    { id: 3, class: 'star empty' },
    { id: 4, class: 'star empty' },
    { id: 5, class: 'star empty' }
  ];

  @wire(CurrentPageReference) getStateParameters(currentPageReference) {
    if (currentPageReference) {
      this.apiName = currentPageReference.attributes.apiName;
      this.firstStep = this.apiName.includes('Account');
      this.secondStep = this.showButtonsFinalStep = this.apiName.includes('Case');
    }
  }

  @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
  wiredRecord({ error, data }) {
    if (error && !this.firstStep) {
      this.showToast('Error', error.body.message, 'error');
    } else if (data) {
      this.userOptionSelection = data.fields.Possible_Correct_Option__c.value;
      this.caseStatus = data.fields.Status.value;

      if (this.userOptionSelection === 'Primera') {
        this.userSolution = data.fields.First_Solution__c.value;
      } else if (this.userOptionSelection === 'Segunda') {
        this.userSolution = data.fields.Second_Solution__c.value;
      } else if (this.userOptionSelection === 'Tercera') {
        this.userSolution = data.fields.Third_Solution__c.value;
      }

      this.responsibleOptionSelection = data.fields.Final_Consultation_131_Option__c.value;

      if (this.responsibleOptionSelection === undefined || this.responsibleOptionSelection === null) {
        this.handleAlertClick();
      }

      this.responsibleSolution = data.fields.Consultation_131_Solution__c.value;
    }
  }

  connectedCallback() {
    this.loadPicklistValues();
  }

  async handleAlertClick() {
    await LightningAlert.open({
      message: 'Tu consulta 131 esta en proceso de ser revisada.',
      theme: 'error',
      label: 'Error!'
    });
    this.closeModal();
  }

  loadPicklistValues() {
    getPicklistValues()
      .then((result) => {
        this.solucionOptions = result.map((value) => {
          return { label: value, value: value };
        });
      })
      .catch((error) => {
        console.log(error);
        this.showToast('Error', 'Error al cargar las opciones de la picklist', 'error');
      });
  }

  handleInputChange(event) {
    const field = event.target.name;
    const value = event.target.value;

    if (field === 'consulta') {
      this.consulta = value;
      this.consultaLength = value.length;
    } else if (field === 'solucion1') {
      this.solucion1 = value;
      this.solucion1Length = value.length;
    } else if (field === 'solucion2') {
      this.solucion2 = value;
      this.solucion2Length = value.length;
    } else if (field === 'solucion3') {
      this.solucion3 = value;
      this.solucion3Length = value.length;
    } else if (field === 'posibleSolucion') {
      this.posibleSolucion = value;
    } else if (field === 'newConsultation') {
      this.newConsultation = value;
    }
  }

  handleNewConsultaChange(event) {
    this.newConsulta = event.target.checked;
  }

  handleCreateConsultation() {
    if (this.validateForm()) {
      this.isLoading = true;
      this.consultationObj.AccountId = this.recordId;
      this.consultationObj.Consulta = this.consulta;
      this.consultationObj.Solucion1 = this.solucion1;
      this.consultationObj.Solucion2 = this.solucion2;
      this.consultationObj.Solucion3 = this.solucion3;
      this.consultationObj.PosibleSolucion = this.posibleSolucion;

      createCase({
        consultation131DTO: this.consultationObj,
        currentUser: USER_ID
      })
        .then((result) => {
          if (result.success) {
            this.showToast('Éxito', 'Consulta creada con exito', 'success');
            this.closeModal();
          } else {
            this.showToast('Error', result.message, 'error');
          }
        })
        .catch((error) => {
          this.isLoading = false;
          console.log(error);
          this.showToast('Error', 'Error al guardar el formulario', 'error');
        });
    }
  }

  handleCalification() {
    this.isCalificationStep = true;
    this.firstStep = false;
    this.secondStep = false;
  }

  handleStarClick(event) {
    const index = parseInt(event.currentTarget.dataset.index, 10);
    this.selectedRating = index;
    this.updateStars(index);
  }

  handleStarHover(event) {
    const index = parseInt(event.currentTarget.dataset.index, 10);
    this.updateStars(index);
  }

  handleStarMouseOut() {
    this.updateStars(this.selectedRating);
  }

  updateStars(rating) {
    this.stars = this.stars.map((star) => {
      return { ...star, class: star.id <= rating ? 'star filled' : 'star empty' };
    });
  }

  handleCloseCalification() {
    if (this.selectedRating !== 0) {
      this.isLoading = true;
      closeConsultation({
        caseId: this.recordId,
        rating: this.selectedRating,
        caseComment: this.newConsultation
      })
        .then((result) => {
          if (result.success) {
            this.showToast('Éxito', 'Consulta cerrada con exito', 'success');
            this.closeModal();
          } else {
            this.showToast('Error', result.message, 'error');
          }
        })
        .catch((error) => {
          console.log(error);
          this.showToast('Error', 'Error al cerrar la consulta', 'error');
          this.isLoading = false;
        });
    } else {
      this.isRatingRequired = true;
    }
  }

  validateForm() {
    const allValid = [...this.template.querySelectorAll('lightning-textarea, lightning-combobox')].reduce(
      (validSoFar, inputCmp) => {
        inputCmp.reportValidity();
        return validSoFar && inputCmp.checkValidity();
      },
      true
    );
  
    if (
      (this.solucion1 && this.solucion1.length < 50) || 
      (this.solucion2 && this.solucion2.length < 50) || 
      (this.solucion3 && this.solucion3.length < 50)
    ) {
      this.showToast('Error', 'Cada solución debe tener al menos 50 caracteres.', 'error');
      return false;
    }
  
    if (!allValid) {
      this.showToast('Error', 'Todos los campos son requeridos.', 'error');
      return false;
    }
  
    return true;
  }
  

  showToast(title, message, variant) {
    const event = new ShowToastEvent({
      title: title,
      message: message,
      variant: variant
    });
    this.dispatchEvent(event);
  }

  backStep() {
    this.isCalificationStep = false;
    this.secondStep = true;
  }

  closeModal() {
    const closeEvent = new CustomEvent('closemodal');
    this.dispatchEvent(closeEvent);
  }
}