import getAttachmentsVisibility from '@salesforce/apex/valDocumentsBuyerMontseController.getBlock1AttachmentsVisibility';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerMontseBlock1 extends LightningElement {

    @api valid
    attachmentCardsData

    showSpinner = true

    // Variables for Tu valoración screen
    yourValorationVisible = false
    yourValorationPending = false
    yourValorationInValidation = false
    yourValorationError = false

    watchDocumentsVisible = false

    // Component Labels
    LABELS = {
        YourValorationPendingBody: 'Esperando documentación',
        YourValorationInValidationBody: 'Validando documentación',
        YourValorationErrorBody: 'Error en la documentación',

        DNITitle: "Adjunta tu DNI",
        DNITitleError: "Error en tu DNI",
        DNISubtitle: "IDENTIFICACIÓN NECESARIA",
        DNIBody: "Por motivos de seguridad y para asegurar la privacidad y la propiedad de los datos que has proporcionado, necesitamos que adjuntes ",
        DNIBodyStrong: "fotografía de tu DNI (parte frontal)",
        DNIBodyStrongError: "Error en el DNI:",
    }

    // DocumentTypification__c sObject Type__c picklist field values
    CONSTANTS = {
        DNI_DOCUMENT_TYPIFICATION: 'DNI',
    }

    connectedCallback() {
        this.getAttachments()
        this.showSpinner = false
    }


    /*
    *
    *   HANDLERS
    * 
    */
    travelToPendingCard(event) {
        const scrollElement = this.template.querySelector(this.pendingLink)
        if (scrollElement) {
            scrollElement.scrollIntoView({ behavior: 'smooth' })
        }
    }

    travelToErrorCard(event) {
        const scrollElement = this.template.querySelector(this.rejectedLink)
        if (scrollElement) {
            scrollElement.scrollIntoView({ behavior: 'smooth' })
        }
    }


    /*
    *
    *   GETTERS
    * 
    */
    get pendingLink() {
        if(this.dniInfo.fileNew) {
            return '.dniArticle'
        } else {
            return null
        }
    }

    get rejectedLink() {
        if(this.dniInfo.fileRejected) {
            return '.dniArticle'
        } else {
            return null
        }
    }

    get dniInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.DNI_DOCUMENT_TYPIFICATION) || false
    }

    get allFilesNew() {
        let allFilesNew = true
        for(const num in this.attachmentCardsData) {
            if(!this.attachmentCardsData[num].fileNew) {
                allFilesNew = false
            }
        }
        return allFilesNew
    }


    /*
    *
    *   PRIVATE METHODS
    * 
    */
    checkValoration() {

        if(this.allFilesNew) {
            this.yourValorationVisible = false

        } else if(this.rejectedLink !== null) {
            this.yourValorationError = true
            this.yourValorationVisible = true
            this.yourValorationPending = false
            this.yourValorationInValidation = false

        } else if(this.pendingLink !== null) {
            this.yourValorationError = false
            this.yourValorationVisible = true
            this.yourValorationPending = true
            this.yourValorationInValidation = false

        } else {
            this.yourValorationError = false
            this.yourValorationVisible = true
            this.yourValorationPending = false
            this.yourValorationInValidation = true
        }
    }


    getAttachments() {
        getAttachmentsVisibility({ recordId: this.valid })
        .then(result => {
            this.attachmentCardsData = result
            this.checkValoration()
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }
}