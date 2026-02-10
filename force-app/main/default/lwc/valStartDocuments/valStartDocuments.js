import getBuyerPersona from '@salesforce/apex/ValStartDocumentsController.getBuyerPersona';
import getUserValoration from '@salesforce/apex/ValStartDocumentsController.getUserValoration';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { LightningElement } from 'lwc';

export default class ValStartDocuments extends LightningElement {

    valid
    showSpinner = true
     
    // Screen visibilities variable
    buyersVisibility

    connectedCallback() {
        getUserValoration()
        .then(result => {
            this.valid = result
            getBuyerPersona({ valoracionId: this.valid })
            .then(result => {
                this.buyersVisibility = result;
                this.showSpinner = false;
            })
            .catch(error => {
                console.error('ERROR: ', error)
                const evt = new ShowToastEvent({
                    title: 'Error en la valoración',
                    message: error.body.message,
                    variant: 'error',
                    mode: 'dismissable'
                });
                this.dispatchEvent(evt);
            })
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }
}