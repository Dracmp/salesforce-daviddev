import { LightningElement, api } from "lwc";
import findProvinces from "@salesforce/apex/WebCalculatorIpController.getProvincias";
import getValorationUrl from '@salesforce/apex/WebCalculatorIpController.getValorationUrl';
import checkEmail from '@salesforce/apex/WebCalculatorIpController.validateEmail';
import checkPhone from '@salesforce/apex/WebCalculatorIpController.validatePhone';
import duplicateEmail from '@salesforce/apex/WebCalculatorIpController.findDuplicateEmail';
import duplicateLeads from '@salesforce/apex/WebCalculatorIpController.findDuplicateLeads';

export default class WebCalculatorPersonalData extends LightningElement {
  @api form;
  @api getStep; 
  provinces = [];
  showDatosIniciales = true;
  showDatosPersonales = false;showResultados = false;showPrevQuestions = false;showNoCualifica = false;

  renderedCallback() { 
     switch (this.getStep) {        
      case 8:
        this.showDatosIniciales = false;
        this.showDatosPersonales = true;
        break;
      case 9:
        this.showDatosIniciales = this.showDatosPersonales = false;
        if(this.form.valorationId){    
          this.showDuplicateValoration = true;       
        }else if(this.form.leadId) {
          this.showDuplicateLead = true;  
        }
        this.showResultados = true;   
        break;
      case 10:
        this.showResultados = false;
        this.showPrevQuestions = true;
        this.renderKillerQuestions();
        break;
      case 11:
        this.showDatosIniciales = this.showPrevQuestions = false;
        this.showNoCualifica = true;
        break;
     }       
  }

  renderKillerQuestions(){
    const _form = { ...this.form };
    this.showTieneInformes = this.showHaSolicitado = this.showTieneFecha = true;
    switch (this.form.BuyerPersona) {
      case 'persona_4':
        this.showTieneInformes = this.showHaSolicitado = this.showTieneFecha = false;
        _form.HasMedicalReports = true;
        break;
      case 'persona_9':
        this.showTieneInformes = this.showHaSolicitado = this.showTieneFecha = false;
        _form.HasMedicalReports = true;
        break;
      case 'persona_8':
        this.showHaSolicitado = this.showTieneFecha = false;
        break;
      default:
        break;
    }
    this.updateForm(_form);
  }

  connectedCallback() {    
    this.renderProvinces(); 
    if(this.form.Edad){
      this.carenciaGenerica = this.renderCarenciaGenerica(this.form.Edad);
      this.carenciaEspecifica = this.renderCarenciaEspecifica(this.form.Edad);
    } 
    this.checkCumpleRequisitos(this.form.BuyerPersona, this.form.AnyosCotizados, this.form.AnyosCotizadosUltimosDiez, this.form.Contingencia, this.form.Edad);
  }

  handleSelection(event){
    const option = event.currentTarget.value;
    const optionChecked = this.template.querySelector("input[value='"+option+"']").checked;
    const _form = { ...this.form };

    switch (option) {
      case 'HasMedicalReports':
        _form.HasMedicalReports = optionChecked ? true : false;         
        break;
      case 'HasLawyer':
        _form.HasLawyer = optionChecked ? true : false;         
        break;
      case 'HasMedicalTribunalDate':
        _form.HasMedicalTribunalDate = optionChecked ? true : false;         
        break;
      case 'HasRequestedIP':
        _form.HasRequestedIP = optionChecked ? true : false;        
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

    this.updateForm(_form);
  }

  handleEmail(event){
    const value = event.currentTarget.value ? event.currentTarget.value.trim() : null;
    const _form = { ...this.form };
    this.isCorrectEmail(value,_form);
  }

  handlePhone(event){
    const value = event.currentTarget.value ? event.currentTarget.value.trim() : null;
    const _form = { ...this.form };
    this.isCorrectPhone(value,_form);
  }

  handleChange(event) {
    const fieldName = event.currentTarget.dataset.name;
    const value = event.currentTarget.value ? event.currentTarget.value.trim() : null;
    const _form = { ...this.form };

    switch (fieldName) {   
        case 'birthdate':
          _form.FechaNacimiento = value;
          break;
        case 'province':
          _form.Provincia = value;
          break;    
        case 'firstName':
          _form.Nombre = value;
          break;
        case 'lastName':
          _form.Apellidos = value;
          break;
        default:
          break;
    }  
    this.updateForm(_form);         
  } 

  isCorrectPhone(textPhone,_form){
    checkPhone({ phone: textPhone }).then((result) => {
      if (result.valid) {
        this.showWrongPhone = false;        
        _form.Phone = textPhone;
        duplicateLeads({ phone: textPhone, email: null })
          .then((leadId) => {
          if(leadId){
            _form.leadId = leadId; 
          }  
          this.updateForm(_form); 
          return;    
          })
          .catch((error) => {
            console.error('Error al llamar a duplicateLeads:', error);
          });
      } else {
        this.showWrongPhone = true;
        return;
      }
    })
    .catch((error) => {
      console.error('Error en checkPhone: ', error);
    }); 
  }

  isCorrectEmail(textEmail,_form){
    checkEmail({ email: textEmail })
      .then((result) => {
        if (result.valid) {
          this.showWrongEmail = false;
          duplicateEmail({ email: textEmail })
            .then((duplicateResult) => {
              _form.Email = textEmail;
              if (duplicateResult.found) {               
                _form.valorationId = duplicateResult.valorationId;              
                this.updateForm(_form); 
                return;
              } else {
                duplicateLeads({ phone: null, email: textEmail })
                  .then((leadId) => {
                  if(leadId){
                    _form.leadId = leadId; 
                  } 
                  this.updateForm(_form); 
                  return;    
                  })
                  .catch((error) => {
                    console.error('Error al llamar a duplicateLeads:', error);
                  });
              } 
            })
            .catch((error) => {
              console.error('Error en duplicateEmail: ', error);
            });
        }else {
          this.showWrongEmail = true;
          return;
        }   
      })
      .catch((error) => {
        console.error('Error en checkEmail: ', error);
      }); 
  }
  
  checkCumpleRequisitos(buyerPersona, anyosCotizados, anyosCotizadosUltimosDiez, contingencia, edad){  
    if(buyerPersona && anyosCotizados && anyosCotizadosUltimosDiez && contingencia){
      const _form = { ...this.form };
      _form.CumpleRequisitosJuridicos =
        buyerPersona === 'persona_4' ||
        buyerPersona === 'persona_3' ||
        (
          (
            (
              (anyosCotizados || 0) >= this.carenciaGenerica &&
              (anyosCotizadosUltimosDiez|| 0) >= this.carenciaEspecifica
            ) ||
            contingencia!== 'Enfermedad común'
          ) &&
          edad <= 67
        );      
      this.updateForm(_form);      
    }       
  }

  updateForm(form){
    this.form = form;
    this.dispatchEvent(new CustomEvent('formactualizado', { detail: this.form }));
  }

  renderCarenciaGenerica(age) {
    if (age <= 30) {
      return (age - 16) / 3;
    }
    if (age <= 40) {
      return 5;
    }
    if (age < 70) {
      return (age - 20) / 4;
    }
    return 0;
  }
  
  renderCarenciaEspecifica(age) {
    return age > 30 ? (age - 20) / 4 / 5 : 0;
  }

  handleClickPremium() {
    window.open('https://www.campmanyabogados.com/premium', '_blank');
  }

  handleClickValorationRepeted() {
    getValorationUrl({ valorationId: this.form.valorationId })
      .then((urlResult) => {
        if (urlResult.success) {
          if (urlResult.status === '_Iniciada') {
            this.valorationUrl = urlResult.url;
          } else {
            this.valorationUrl = `${urlResult.url}${this.form.valorationId}`;
          }
          window.location.href = this.valorationUrl;
        }
      })
      .catch((error) => {
        console.error('Error al llamar a getValorationUrl:', error);
      });
  }

  renderProvinces(){
    findProvinces()  
      .then((result) => {
        
        if (result) {
          const _provinces = [];
          Object.entries(result).forEach(([key, value]) => {
          _provinces.push({ label: value, value: key });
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

          this.provinces = _provinces;
        }  
        })
        .catch((error) => {
            console.error('Error en findProvinces: ', error);
        });
  }

  get age() {
    if (this.form.FechaNacimiento) {
      const today = new Date();
      let age = today.getFullYear() - new Date(this.form.FechaNacimiento).getFullYear();
      let m = today.getMonth() - new Date(this.form.FechaNacimiento).getMonth();
      if (m < 0 || (m === 0 && today.getDate() < new Date(this.form.FechaNacimiento).getDate())) {
        age--;
      }
      return age;
    }
    return undefined;
  }

  get showAge() {
    return this.age >= 0;
  } 

  get maxBirthdate() {
    const d = new Date();
    d.setFullYear(d.getFullYear() - 16);
    return d.toISOString().split('T')[0];
  } 
  
  get minBirthdate() {
    const d = new Date();
    d.setFullYear(d.getFullYear() - 67);
    return d.toISOString().split('T')[0];
  }

  get isOlderThan67() {
    return this.form.Edad > 67;
  }
}