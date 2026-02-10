import { api, LightningElement, track, wire } from 'lwc';

//Apex
import createTypification from '@salesforce/apex/ValMainDocumentTypificationController.createTypification';
import getDocumentTypificationByContentDocument from '@salesforce/apex/ValMainDocumentTypificationController.getDocumentTypificationByContentDocument';

export default class ValTypificationResolucionINSS extends LightningElement {
    @api doc;
    @api client;

    @track showSpinner = false;
    documentTypificationData;

    @wire(getDocumentTypificationByContentDocument, { contentDocumentId: '$doc.contentDocumentId' })
    wiredDocTypification({ error, data }) {
        if (data) {
            console.log('DocumentTypification Data:', data);
            this.documentTypificationData = data;
        } else if (error) {
            console.error('Error loading DocumentTypification:', error);
        }
    }

    get documentTypificationId() {
        return this.documentTypificationData?.Id || '';
    }

    @api
    createTypification() {
        //Se comprueba que todos los campos se rellenaron bien
        let allValid = [...this.template.querySelectorAll(".ob-input")];
        let isValid = allValid.reduce((validSoFar, inputFields) => {
            inputFields.reportValidity();
            return validSoFar && inputFields.reportValidity();
        }, true);

        if (isValid) {
            this.showSpinner = true;
            this.doc = { ...this.doc, ['documentDate']: this.template.querySelector('lightning-input[data-name="DocumentDate__c"]').value }
            
            createTypification({ client: JSON.stringify(this.client), doc: JSON.stringify(this.doc) })
                .then(result => {
                    console.log('Result', result);
                    this.showSpinner = false;
                    this.dispatchEvent(new CustomEvent('closemodal', { detail: { Id: result } }));

                })
                .catch(error => {
                    console.error('Error:', error);
                    this.showSpinner = false;
                });
        }
    }
}