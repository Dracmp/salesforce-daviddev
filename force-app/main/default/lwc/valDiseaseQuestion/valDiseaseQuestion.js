import updateDiseaseInformation from '@salesforce/apex/ValDocumentDiseaseController.updateDiseaseInformation';
import { api, LightningElement, track } from 'lwc';

export default class ValDiseaseQuestion extends LightningElement {

    @api disease
    @api diseasefield

    @api title
    @api body
    @api bodystrong
    @api bodyafterstrong
    @api placeholder
    @api defaultvalue
    @api type
    @api showcheckbox = false
    @api checkboxtext
    @api checkboxfield
    @api finalquestion = false

    @track value
    checkboxValue = false

    connectedCallback() {
        this.value = this.defaultvalue
    }


    // HANDLER METHODS
    inputChanged(event) {
        this.value = event.target.value;
    }

    handleSend(event) {
        updateDiseaseInformation({ recordId: this.disease.Id, fieldToUpdate: this.diseasefield, value: this.value, type: this.type, finalQuestion: this.finalquestion, checkboxValue: this.checkboxValue, checkboxField: this.checkboxfield })
        .then(result => {
            this.dispatchEvent(new CustomEvent('returnanswer', {detail: {fieldApiName: this.diseasefield}}))
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }

    handleCheckboxChange(event) {
        this.checkboxValue = event.target.checked
    }


    // GETTERS
    get isTextArea() {
        return (this.type === 'textarea');
    }
}