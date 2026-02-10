import getRequiredDocuments from '@salesforce/apex/ValAllDocumentsViewController.getRequiredDocuments';
import getValorationDocuments from '@salesforce/apex/ValAllDocumentsViewController.getValorationDocuments';
import { api, LightningElement, track } from 'lwc';

export default class ValAllDocumentsView extends LightningElement {
    
    @api recordId
    @track showSpinner = true

    block0Docs = []
    block1Docs = []
    block2Docs = []
    block3Docs = []

    documents = []
   
    activeSections = ['block0', 'block1', 'block2', 'block3'];


    async connectedCallback() {
        this.documents = await getValorationDocuments({ recordId: this.recordId })
        .catch(error => {
            console.error('ERROR: ', error)
        })

        getRequiredDocuments({ recordId: this.recordId })
        .then(result => {

            const mapDocument = (type) => {
                return {
                    type,
                    validated: !!this.documents.find(doc => doc.docType === type)?.fileValidated,
                    pending: !!this.documents.find(doc => doc.docType === type)?.fileInValidation,
                    rejected: !!this.documents.find(doc => doc.docType === type)?.fileRejected,
                    new: !!this.documents.find(doc => doc.docType === type)?.fileNew
                }
            }
            this.block1Docs = (result.block1Docs || []).map(mapDocument)
            this.block0Docs = (result.block0Docs || []).map(mapDocument)
            this.block2Docs = (result.block2Docs || []).map(mapDocument)
            this.block3Docs = (result.block3Docs || []).map(mapDocument)

            this.showSpinner = false
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }


    /*
    *
    *   GETTERS
    * 
    */
    get block0Documents() {
        return this.block0Docs.length > 0
    }

    get block1Documents() {
        return this.block1Docs.length > 0
    }

    get block2Documents() {
        return this.block2Docs.length > 0
    }

    get block3Documents() {
        return this.block3Docs.length > 0
    }
}