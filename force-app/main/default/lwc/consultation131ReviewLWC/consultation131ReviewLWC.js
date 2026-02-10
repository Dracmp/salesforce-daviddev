import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import FINAL_CONSULTATION_OPTION from '@salesforce/schema/Case.Final_Consultation_131_Option__c';
import updateCaseSolution from '@salesforce/apex/Consultation131Controller.updateCaseSolution';
import updateResponsible from '@salesforce/apex/Consultation131Controller.updateCaseResponsible';
import createKnowledgeArticle from '@salesforce/apex/Consultation131Controller.createKnowledgeArticle';
import closeNullConsultation from '@salesforce/apex/Consultation131Controller.closeNullConsultation';

const FIELDS = [
  'Case.Id',
  'Case.First_Solution__c',
  'Case.Second_Solution__c',
  'Case.Third_Solution__c',
  'Case.Possible_Correct_Option__c',
  'Case.Consultation__c'
];

export default class Consultation131ReviewLWC extends LightningElement {
  @api recordId;
  recordTypeId;
  solucion1;
  solucion2;
  solucion3;
  posibleSolucionCorrecta;
  solucionPicklistOptionCorrecta;
  solucionCorrecta;
  solucionOptions = [];

  newResponsibleId;
  knowledgeExist;
  articleId;

  isLoading = false;
  isEditable1 = true;
  isEditable2 = true;
  isEditable3 = true;
  isEditablePicklist = false;

  showMainForm = true;
  showResponsibleCheckbox = true;
  showKnowledgeCheckbox = true;
  showCustomSolutionField = false;
  changeResponsible = false;
  showButtons = true;
  articleSelected = false;
  newResponsibleSelected = false;
  showBackButton = false;

  //Calification Part
  isRatingRequired = false;
  isCalificationStep = false;
  selectedRating = 0;

  stars = [
    { id: 1, class: 'star empty' },
    { id: 2, class: 'star empty' },
    { id: 3, class: 'star empty' },
    { id: 4, class: 'star empty' },
    { id: 5, class: 'star empty' }
  ];

  //Knowledge Part
  addToKnowledge = false;
  articleTitle;
  isKnowledgeStep = false;

  //Null Part
  isNullOption = false;
  nullSolution;

  @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
  wiredRecord({ error, data }) {
    if (error) {
      this.showToast('Error', error.body.message, 'error');
    } else if (data) {
      this.recordTypeId = data.recordTypeInfo.recordTypeId;
      this.consulta = data.fields.Consultation__c.value;
      this.solucion1 = data.fields.First_Solution__c.value;
      this.solucion2 = data.fields.Second_Solution__c.value;
      this.solucion3 = data.fields.Third_Solution__c.value;
      this.posibleSolucionCorrecta = data.fields.Possible_Correct_Option__c.value;
    }
  }

  @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: FINAL_CONSULTATION_OPTION })
  getConsultationPicklist({ error, data }) {
    if (error) {
      this.showToast('Error', error.body.message, 'error');
    } else if (data) {
      this.solucionOptions = data.values;
    }
  }

  handleInputChange(event) {
    const field = event.target.name;
    if (['solucion1', 'solucion2', 'solucion3', 'customSolution'].includes(field)) {
      this[field] = event.target.value;
    }

    if (field === 'solucion1') {
      this.solucionPicklistOptionCorrecta = 'Primera';
      this.solucionCorrecta = this.solucion1
      this.isEditablePicklist = true;
    } else if (field === 'solucion2') {
      this.solucionPicklistOptionCorrecta = 'Segunda';
      this.solucionCorrecta = this.solucion2
      this.isEditablePicklist = true;
    } else if (field === 'solucion3') {
      this.solucionPicklistOptionCorrecta = 'Tercera';
      this.solucionCorrecta = this.solucion3
      this.isEditablePicklist = true;
    } else if (field === 'customSolution') {
      this.solucionCorrecta = this.customSolution;
      this.isEditablePicklist = true;
    }
  }

  handleCorrectSolutionChange(event) {
    this.solucionPicklistOptionCorrecta = event.target.value;
    if (this.solucionPicklistOptionCorrecta === 'Primera') {
      this.showCustomSolutionField = false;
      this.solucionCorrecta = this.solucion1;
    } else if (this.solucionPicklistOptionCorrecta === 'Segunda') {
      this.showCustomSolutionField = false;
      this.solucionCorrecta = this.solucion2;
    } else if (this.solucionPicklistOptionCorrecta === 'Tercera') {
      this.showCustomSolutionField = false;
      this.solucionCorrecta = this.solucion3;
    } else if (this.solucionPicklistOptionCorrecta === 'Nula') {
      this.isNullOption = true;
      this.showMainForm = false;
      this.showKnowledgeCheckbox = false;
      this.showResponsibleCheckbox = false;
      this.showButtons = false;
    } else {
      this.showCustomSolutionField = true;
    }
  }

  toggleEdit1() {
    this.isEditable1 = !this.isEditable1;
  }

  toggleEdit2() {
    this.isEditable2 = !this.isEditable2;
  }

  toggleEdit3() {
    this.isEditable3 = !this.isEditable3;
  }


  handleSubmit() {
    if (!this.validateForm()) {
      return;
    }
      this.knowledgeExist = false;
      this.handleCalification();
  }

  handleSave() {
    if (this.articleId !== undefined) {
      this.addArticleToResponse();
    }
    if (this.selectedRating !== 0) {
      this.isLoading = true;
      updateCaseSolution({
        caseId: this.recordId,
        solucionCorrecta: this.solucionCorrecta,
        solucionPicklistOptionCorrecta: this.solucionPicklistOptionCorrecta,
        rating: this.selectedRating
      })
        .then((result) => {
          this.isLoading = false;
          if (result.success) {
            this.showToast('Consulta Actualizada', result.message, 'success');
            if (this.articleId !== undefined) {
              this.closeModal();
            } else {
              this.isKnowledgeStep = true;
              this.isCalificationStep = false;
              this.showBackButton = false;
              this.showMainForm = false;
            }
          } else {
            this.showToast('Error', result.message, 'error');
          }
        })
        .catch((error) => {
          this.isLoading = false;
          console.log(error);
          this.showToast('Error', 'Error al guardar el formulario', 'error');
        });
    } else {
      this.isRatingRequired = true;
    }
  }

  backStep() {
    this.showBackButton = false;
    this.changeResponsible = false;
    this.knowledgeExist = false;
    this.showMainForm = true;
    this.showResponsibleCheckbox = true;
    this.showKnowledgeCheckbox = true;
    this.showButtons = true;
  }

  addArticleToResponse() {
    this.solucionCorrecta =
      this.solucionCorrecta +
      '\nArticulo referenciado: ' +
      window.location.origin +
      '/lightning/r/Knowledge__kav/' +
      this.articleId +
      '/view';
  }


  //Responsible Part
  handleNewResponsible(event) {
    this.newResponsibleId = event.detail.recordId;
  }

  handleResponsibleChange(event) {
    this.changeResponsible = event.target.checked;
    if (this.changeResponsible) {
      this.showMainForm = false;
      this.showKnowledgeCheckbox = false;
      this.showBackButton = true;
      this.showButtons = false;
    } else {
      this.showMainForm = true;
      this.showKnowledgeCheckbox = true;
      this.showBackButton = true;
    }
  }

  handleSaveNewResponsible() {
    if (this.newResponsibleId !== undefined) {
     this.updateResposible();
    }
  }

  updateResposible() {
    this.isLoading = true;
    updateResponsible({ caseId: this.recordId, newResponsibleId: this.newResponsibleId })
      .then((result) => {
        this.isLoading = false;
        if (result.success) {
          this.showToast('Éxito', result.message, 'success');
          this.closeModal();
        } else {
          this.showToast('Error', result.message, 'error');
        }
      })
      .catch((error) => {
        this.isLoading = false;
        console.log(error);
        this.showToast('Error', 'Error al guardar la solución', 'error');
      });
  }
  
  //Calification Part
  handleCalification() {
    if (this.validateForm()) {
      this.showBackButton = true;
      this.showMainForm = false;
      this.showResponsibleCheckbox = false;
      this.showKnowledgeCheckbox = false;
      this.isCalificationStep = true;
    }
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

  //Knowledge Part
  handleAddKnowledge(event) {
    this.articleId = event.detail.recordId;
  } 

  
  handleKnowledgeChange(event) {
    this.knowledgeExist = event.target.checked;
    if (this.knowledgeExist) {
      this.articleSelected = false;
      this.showMainForm = false;
      this.showResponsibleCheckbox = false;
      this.showButtons = false;
    } else {
      this.showMainForm = true;
      this.showResponsibleCheckbox = true;
      this.showButtons = true;
    }
  }


  handleSaveKnowledge() {
    if (this.articleId !== undefined) {
      this.articleSelected = true;
      this.showMainForm = true;
      this.showResponsibleCheckbox = true;
      this.showButtons = true;
    }
  }

  handleAddToKnowledge(event) {
    this.addToKnowledge = event.target.checked;
  }

  handleTitleChange(event) {
    this.articleTitle = event.target.value;
  }

  handleCreateArticleAndClose() {
    if (this.addToKnowledge && this.articleTitle) {
      this.isLoading = true;
      createKnowledgeArticle({
        title: this.articleTitle,
        consulta: this.consulta,
        solucion: this.solucionCorrecta
      })
        .then(() => {
          this.isLoading = false;
          this.showToast('Éxito', 'El artículo de Knowledge se ha creado correctamente.', 'success');
          this.closeModal();
        })
        .catch((error) => {
          this.isLoading = false;
          console.log(error);
          this.showToast('Error', 'Hubo un error al crear el artículo.', 'error');
        });
    } else {
      this.showToast('Error', 'Debe introducir un título para el artículo.', 'error');
    }
  }

  backStepKnowledge() {
    this.knowledgeExist = false;
    this.showMainForm = true;
    this.showResponsibleCheckbox = true;
    this.showButtons = true;
  }

  //Null Part
  handleNullSolutionChange(event) {
    this.nullSolution = event.target.value;
  }

  handleSaveNullOption() {
    this.isLoading = true;
    closeNullConsultation({
      caseId: this.recordId,
      nullSolution: this.nullSolution
    })
      .then((result) => {
        this.isLoading = false;
        if (result.success) {
          this.showToast('Consulta Cerrada', result.message, 'success');
          this.closeModal();
        } else {
          this.showToast('Error', result.message, 'error');
        }
      })
  }

  backStepNull() {
    this.isNullOption = false;
    this.showMainForm = true;
    this.showKnowledgeCheckbox = true;
    this.showResponsibleCheckbox = true;
    this.showButtons = true;
    this.solucionPicklistOptionCorrecta = undefined;
  }

  //Validations
  validateForm() {
    if (!this.solucionCorrecta) {
      this.showToast('Error', 'La solución correcta es requerida.', 'error');
      return false;
    }
    if (this.solucionPicklistOptionCorrecta === 'Ninguna' && !this.solucionCorrecta) {
      this.showToast('Error', 'Selecciona una opción válida o ingresa una solución personalizada.', 'error');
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

  closeModal() {
    const closeEvent = new CustomEvent('closemodal');
    this.dispatchEvent(closeEvent);
  }
}