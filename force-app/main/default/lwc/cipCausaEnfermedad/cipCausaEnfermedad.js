import { LightningElement, api } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import getDiseases from '@salesforce/apex/CipCausaEnfermedadController.getDiseases';
import getPicklistValues from '@salesforce/apex/CipCausaEnfermedadController.getPicklistSpecialityValues';
import saveDisease from '@salesforce/apex/CipCausaEnfermedadController.createDisease';


export default class CipCausaEnfermedad extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview;

  diseasePrimarySearchBar;
  diseaseSecondarySearchBar;

  diseaseOptions = [];
  secondaryDiseaseOptions = [];
  selectedPrimaryDisease;
  selectedPrimaryDiseaseLabel;
  selectedSecondaryDiseaseList = [];
  specialityOptions = [];
  inputIntentionMap = [];
  debounceTimeout;
  secondDisease;
  contingenciaDisease;

  showFirstSearchBar = true;
  showSecondSearchBar = false;
  showPrimaryPicklist = false;
  showDiseaseNotFound = false;
  showSecondPicklist = false;
  showPrimaryDisease = false;
  showSecondaryDiseaseList = false;
  showInputIntentionMap = false;
  showReasonDisease = false;
  showContainer = false;
  showSpinner = false;

  labelSearchMainDisease;
  labelSearchSecondDisease;

  get preventNext() {
    return !((this.selectedPrimaryDisease ||Object.keys(this.inputIntentionMap).length !== 0) && this.interview.Contingencia__c);
  }

  handleInputChange(event) {
    clearTimeout(this.debounceTimeout);
    this.handleResetForm();
    this.selectedPrimaryDisease = '';
    this.diseasePrimarySearchBar = event.target.value.trim();

    if (this.diseasePrimarySearchBar.length >= 3) {
      this.debounceTimeout = setTimeout(() => {
        this.searchDiseases(this.diseasePrimarySearchBar, 'primary');
      }, 500);
    } else {
      this.diseaseOptions = [];
    }
  }

  handleSecondaryInputChange(event) {
    const secondSearchBar = this.template.querySelector('.secondSearchBar');
    secondSearchBar.setCustomValidity('');
    secondSearchBar.reportValidity();
    this.showSecondPicklist = false;

    clearTimeout(this.debounceTimeout);
    this.diseaseSecondarySearchBar = event.target.value.trim();

    if (this.diseaseSecondarySearchBar.length >= 3) {
      this.debounceTimeout = setTimeout(() => {
        this.searchDiseases(this.diseaseSecondarySearchBar, 'secondary');
      }, 400);
    } else {
      this.secondaryDiseaseOptions = [];
    }
  }

  searchDiseases(query, type) {
    this.showSpinner = true;
    getDiseases({ param: query })
      .then((result) => {
        if (result.found) {
          const diseaseMap = result.diseases;
          const options = Object.keys(diseaseMap).map((diseaseId) => ({
            label: diseaseMap[diseaseId].Name,
            value: diseaseId
          }));

          const noDiseaseOption = {
            label: '*No encuentro mi enfermedad*',
            value: 'no-id'
          };
          options.unshift(noDiseaseOption);

          if (type === 'primary') {
            this.diseaseOptions = options;
            this.showPrimaryPicklist = true;
            this.showDiseaseNotFound = false;
            this.labelSearchMainDisease = 'Estos son los resultados para ' + query + ':';
          } else if (type === 'secondary') {
            this.labelSearchSecondDisease = 'Estos son los resultados para ' + query + ':';
            this.showSecondPicklist = true;
            this.secondaryDiseaseOptions = options;
            this.showDiseaseNotFound = false;
          }
        } else {
          if (type === 'primary') {
            this.diseaseOptions = [];
          } else if (type === 'secondary') {
            this.secondaryDiseaseOptions = [];
          }
          this.showDiseaseNotFound = true;
          this.getPicklistValues();
        }
        this.showSpinner = false;

      })
      .catch((error) => {
        console.error('Error fetching diseases:', error);
      });
  }

  getPicklistValues() {
    getPicklistValues({})
      .then((result) => {
        this.specialityOptions = result.map((value) => {
          return { label: value, value: value };
        });
      })
      .catch((error) => {
        console.error('Error fetching values:', error);
        this.showToast('Error', 'Error al cargar las opciones de la picklist', 'error');
      });
  }

  handlePrimaryDiseaseSelection(event) {
    this.selectedPrimaryDisease = event.detail.value;
    if (this.selectedPrimaryDisease !== 'no-id') {
      this.selectedPrimaryDiseaseLabel = this.diseaseOptions.find(
        (option) => option.value === this.selectedPrimaryDisease
      ).label;

      this.showPrimaryPicklist = false;
      this.showFirstSearchBar = false;
      this.showPrimaryDisease = true;
      this.showSecondSearchBar = true;
      this.selectedSecondaryDiseaseList = [];
      this.showReasonDisease = true;
      this.showContainer = true;
    } else {
      this.showPrimaryDisease = false;
      this.showDiseaseNotFound = true;
      this.showPrimaryPicklist = false;
      this.getPicklistValues();
    }
  }

  handleSecondaryDiseaseSelection(event) {
    const selectedValue = event.detail.value;
    const selectedLabel = this.secondaryDiseaseOptions.find((option) => option.value === selectedValue).label;
    if (selectedValue !== 'no-id') {
      if (!this.checkLimitDisea() && !this.checkDiseaAlreadyAdded(selectedValue)) {
        this.selectedSecondaryDiseaseList = [
          ...this.selectedSecondaryDiseaseList,
          { value: selectedValue, label: selectedLabel }
        ];
        this.showSecondaryDiseaseList = true;
        this.showContainer = true;
        this.showSecondPicklist = false;
        this.secondDisease = undefined;
      }
    } else{
      this.showDiseaseNotFound = true;
      this.showSecondPicklist = false;
      this.getPicklistValues();
    }
  }

  handleSpecialityDiseaseSelection(event) {
    const inputTypeValue = this.showFirstSearchBar ? 'primary' : 'secondary';
    const inputValue = this.showFirstSearchBar ? this.diseasePrimarySearchBar : this.diseaseSecondarySearchBar;
    if (!this.checkLimitDisea()) {
      this.inputIntentionMap = [
        ...this.inputIntentionMap,
        { input: inputValue, speciality: event.detail.value, type: inputTypeValue }
      ];
      this.showInputIntentionMap = this.showSecondSearchBar = inputTypeValue === 'secondary' ? true : false;
    }

    this.showDiseaseNotFound = inputTypeValue === 'primary' ? true : false;
    this.showReasonDisease = true;
    this.secondDisease = undefined;
    this.showContainer = true;
  }

  handleResetForm() {
    this.selectedPrimaryDiseaseLabel = this.selectedPrimaryDisease = undefined;
    this.showFirstSearchBar = true;
    this.showPrimaryPicklist = this.showSecondSearchBar = this.showDiseaseNotFound = this.showReasonDisease = this.showContainer = false;
    this.selectedSecondaryDiseaseList = this.inputIntentionMap = [];
    this.showSecondPicklist = this.showSecondaryDiseaseList = this.showPrimaryDisease = this.showInputIntentionMap = false;
  }

  handleRemoveSecondaryDisease(event) {
    const diseaseIdToRemove = event.currentTarget.dataset.id;
    this.selectedSecondaryDiseaseList = this.selectedSecondaryDiseaseList.filter(
      (disease) => disease.value !== diseaseIdToRemove
    );
    if (this.selectedSecondaryDiseaseList.length === 0) this.showSecondaryDiseaseList = false;
  }

  handleRemoveDiseaseNotFound(event) {
    const diseaseNameToRemove = event.currentTarget.dataset.id;
    this.inputIntentionMap = this.inputIntentionMap.filter((disease) => disease.input !== diseaseNameToRemove);
    this.showInputIntentionMap = this.inputIntentionMap.length > 0 ? true : false;
  }

  checkDiseaAlreadyAdded(diseaseId) {
    const secondSearchBar = this.template.querySelector('.secondSearchBar');
    const isDuplicate =
      this.selectedSecondaryDiseaseList.some((disease) => disease.value === diseaseId) ||
      this.selectedPrimaryDisease === diseaseId;

    secondSearchBar.setCustomValidity(isDuplicate ? 'No puedes añadir enfermedades duplicadas.' : '');
    secondSearchBar.reportValidity();
    return isDuplicate;
  }

  checkLimitDisea() {
    const secondSearchBar = this.template.querySelector('.secondSearchBar');
    const isLimitReached = this.selectedSecondaryDiseaseList.length + this.inputIntentionMap.length >= 3;

    if (secondSearchBar !== null) {
      secondSearchBar.setCustomValidity(isLimitReached ? 'Hay un limite de 3 enfermedades extra.' : '');
      secondSearchBar.reportValidity();
    }

    return isLimitReached;
  }

  renderedCallback() {
    switch (this.interview.Contingencia__c) {
      case '01':
        if (!this.template.querySelector("input[value='accidenteLaboral']").checked) {
          this.template.querySelector("input[value='accidenteLaboral']").checked = true;
        }
        break;
      case '02':
        if (!this.template.querySelector("input[value='accidenteNoLaboral']").checked) {
          this.template.querySelector("input[value='accidenteNoLaboral']").checked = true;
        }
        break;
      case '03':
        if (!this.template.querySelector("input[value='enfermedadComun']").checked) {
          this.template.querySelector("input[value='enfermedadComun']").checked = true;
        }
        break;
      case '04':
        if (!this.template.querySelector("input[value='enfermedadProfesional']").checked) {
          this.template.querySelector("input[value='enfermedadProfesional']").checked = true;
        }
        break;

      default:
        break;
    }
  }

  saveDisease() {

    this.selectedPrimaryDisease = this.selectedPrimaryDisease === 'no-id' ? null : this.selectedPrimaryDisease
    saveDisease({
      mainDiseaseId: this.selectedPrimaryDisease || null,
      interviewId: this.interview.Id,
      secondaryDiseasesMap: this.selectedSecondaryDiseaseList,
      inputDiseaseNotFoundMap: this.inputIntentionMap,
      contingencia: this.contingenciaDisease
    })
      .then((result) => {
       console.log(result);
      })
      .catch((error) => {
        console.error('Error fetching values:', error);
        this.showToast('Error', 'Error al cargar las opciones de la picklist', 'error');
      });
  }

  handleClick(event) {
    var _interview = JSON.parse(JSON.stringify(this.interview));
    var button = event.currentTarget.name;

    switch (button) {
      case 'next':
          this.saveDisease();
        if (
          _interview.BuyerPersona__c === '01' &&
          _interview.Contingencia__c === '01' &&
          !_interview.CambioAntonioMauricio__c
        ) {
          _interview.BuyerPersona__c = '11';
          _interview.CambioAntonioMauricio__c = true;
        }

        this.interview = _interview;

        this.action = 'next';
        this.startProgress = 30;
        this.endProgress = 40;
        break;
      case 'back':
        this.action = 'back';
        this.startProgress = 30;
        this.endProgress = 20;
        break;
      default:
        break;
    }

    this.dispatchEvent(new FlowNavigationNextEvent());
  }

  handleSelection(event) {
    const option = event.currentTarget.value;
    let updatedContingencia = '';

    switch (option) {
      case 'accidenteLaboral':
        updatedContingencia = '01';
        this.contingenciaDisease = 'Accidente de Trabajo';
        break;
      case 'accidenteNoLaboral':
        updatedContingencia = '02';
        this.contingenciaDisease = 'Accidente No Laboral';
        break;
      case 'enfermedadComun':
        updatedContingencia = '03';
        this.contingenciaDisease = 'Enfermedad Común';
        break;
      case 'enfermedadProfesional':
        updatedContingencia = '04';
        this.contingenciaDisease = 'Enfermedad Profesional';
        break;
      default:
        break;
    }

    if (updatedContingencia) {
      this.interview = { ...this.interview, Contingencia__c: updatedContingencia };
    }
  }
}