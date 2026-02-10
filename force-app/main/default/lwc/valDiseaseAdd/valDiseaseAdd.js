import addDisease from '@salesforce/apex/ValDiseaseAddController.addDisease';
import { api, LightningElement, track } from 'lwc';

export default class ValDiseaseAdd extends LightningElement {

    @api valid
    @api title
    @track value


    // HANDLER METHODS
    inputChanged(event) {
        this.value = event.target.value;
    }

    handleSend(event) {
        addDisease({ recordId: this.valid, name: this.value })
            .then(result => {
                this.dispatchEvent(new CustomEvent('return'))
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })
    }
}