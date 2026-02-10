import updateField from '@salesforce/apex/ValAttchmentFieldController.updateField';
import { api, LightningElement } from 'lwc';

export default class ValAttachmentField extends LightningElement {

    @api recordid
    @api type
    @api value = ''
    @api field

    @api title
    @api body
    @api bodystrong
    @api bodyafterstrong
    @api placeholder


    // HANDLER METHODS
    inputChanged(event) {
        this.value = event.target.value;
    }

    handleSend(event) {

        updateField({ recordId: this.recordid, value: this.value, type: this.type, fieldApiName: this.field })
        .then(result => {
            this.dispatchEvent(new CustomEvent('return', {detail: {fieldApiName: this.field}}))
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }


    // GETTERS
    get isTextArea() {
        return (this.type === 'textarea');
    }

    get isDate() {
        return (this.type === 'date');
    }

    get isNumber() {
        return this.type === 'number'
    }
}