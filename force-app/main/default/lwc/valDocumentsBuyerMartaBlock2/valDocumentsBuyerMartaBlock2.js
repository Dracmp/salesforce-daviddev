import getAttachmentsVisibility from '@salesforce/apex/ValDocumentsBuyerMartaController.getBlock2AttachmentsVisibility';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerMartaBlock2 extends LightningElement {

    @api valid
    attachmentCardsData

    showSpinner = true

    // Variables for Tu valoración screen
    yourValorationVisible = true
    yourValorationPending = false
    yourValorationInValidation = false
    yourValorationError = false

    watchDocumentsVisible = false

    // Component Labels
    LABELS = {
        YourValorationPendingBody: 'Esperando documentación',
        YourValorationInValidationBody: 'Validando documentación',
        YourValorationErrorBody: 'Error en la documentación',

        IndemnificationTitle: 'Indemnización',
        IndemnificationTitleError: "Error en tu Indemnización",
        IndemnificationSubtitle: 'DOCUMENTACIÓN LABORAL',
        IndemnificationBody: 'Para valorar si cumples los requisitos necesitamos tu ',
        IndemnificationStrong: 'documento de indemnización.',
        IndemnificationStrongError: "Error en tu indemnización:"
    }

    // DocumentTypification__c sObject Type__c picklist field values
    CONSTANTS = {
        INDEMNIFICATION_DOCUMENT_TYPIFICATION: 'Indemnización'
    }

    connectedCallback() {
        getAttachmentsVisibility({ recordId: this.valid })
            .then(result => {

                this.attachmentCardsData = result;

                this.showSpinner = false
                this.checkValoration()
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })
    }

    // HANDLERS
    handleOtherRegimesChanged(event) {
        getAttachmentsVisibility({valoracionid: this.valid, otherRegimesChecked: event.detail.otherregimes})
            .then(result => {

                this.attachmentCardsData = result.files;
                console.log(this.attachmentCardsData)

                if(this.dniInfo.fileNew && (this.laboralLiveInfo.fileNew || !this.laboralLiveInfo) && (this.contributionBasesInfo || !this.contributionBasesInfo) && 
                    (this.providedServicesInfo.fileNew || !this.providedServicesInfo) && (this.leaveReportInfo.fileNew || !this.leaveReportInfo) && (this.unemployementResolutionInfo.fileNew || !this.unemployementResolutionInfo)) {
                    this.yourValorationVisible = false;

                } else if(this.laboralLiveInfo.fileRejected || this.contributionBasesInfo.fileRejected || this.dniInfo.fileRejected || this.providedServicesInfo.fileRejected || this.leaveReportInfo.fileRejected || this.unemployementResolutionInfo.fileRejected) {
                    this.yourValorationError = true;
                    this.yourValorationVisible = true;
                    this.yourValorationPending = false;

                } else {
                    this.yourValorationVisible = true;
                    this.yourValorationPending = true;
                    this.yourValorationError = false;
                }
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })
    }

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


    // GETTERS
    get pendingLink() {
        if(this.indemnificationInfo.fileNew) {
            return '.indemnificationArticle'
        } else {
            return null
        }
    }

    get rejectedLink() {
        if(this.indemnificationInfo.fileRejected) {
            return '.indemnificationArticle'
        } else {
            return null
        }
    }

    get indemnificationInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.INDEMNIFICATION_DOCUMENT_TYPIFICATION);
        } else {
            return false
        }
    }


    /*
    *
    *   PRIVATE METHODS
    * 
    */
    checkValoration() {
        if(this.rejectedLink !== null) {
            this.yourValorationPending = false
            this.yourValorationInValidation = false
            this.yourValorationError = true

        } else if(this.pendingLink !== null) {
            this.yourValorationPending = true
            this.yourValorationInValidation = false
            this.yourValorationError = false
        } else {
            this.yourValorationPending = false
            this.yourValorationInValidation = true
            this.yourValorationError = false
        }
    }
}