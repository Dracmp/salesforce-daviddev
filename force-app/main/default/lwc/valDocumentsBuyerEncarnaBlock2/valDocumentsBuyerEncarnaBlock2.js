import updateField from '@salesforce/apex/ValAttchmentFieldController.updateField';
import diseaseQuestionsAnswered from '@salesforce/apex/ValDocumentsBuyerAntonioController.diseaseQuestionsAnswered';
import getAttachments from '@salesforce/apex/ValDocumentsBuyerCarolinaController.getBlock0AttachmentsVisibility';
import getNotificationDate from '@salesforce/apex/ValDocumentsBuyerCarolinaController.getNotificationDate';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerEncarnaBlock2 extends LightningElement {

    @api valid

    yourValorationError = false
    yourValorationVisible = false
    yourValorationPending = false
    yourValorationInValidation = false
    yourValorationAnswers = false
    yourValorationValidated = false

    notificationDateValue

    showSpinner = true
    showNotificationDate = false
    medicalInformationQuestionsAnsered = false
    notifcationDate

    show2Block = true
    show3Block = false

    attachmentCardsData

    LABELS = {
        YourValorationAnswersBody: 'Necesitamos que envíes las siguientes fechas',
        YourValorationPendingBody: 'Esperando documentación',
        YourValorationInValidationBody: 'Validando documentación',
        YourValorationErrorBody: 'Error en la documentación',
        YourValorationCompletedBody: 'Documentación completada',

        NotificationDateTitle: 'Fecha notificación',
        NotificationDateBody: 'Introduce la ',
        NotificationDateBodyStrong: 'fecha de notificación ',
        NotificationDateBodyAfterStrong: 'de la valoración.',

        INSSReportTitle: 'Resolución de alta médica',
        INSSReportTitleError: "Error en Resolución de alta médica",
        INSSReportSubtitle: 'DOCUMENTACIÓN NECESARIA',
        INSSReportBody: 'Para valorar si cumples los requisitos necesitamos la ',
        INSSReportStrong: 'resolución ',
        INSSReportBodyAfterStrong: 'en la que se te dió de alta medica por parte del INSS o la mútua.',
        INSSReportStrongError: "Error en la resolución de alta médica:",

        MedicalInformationTitle: 'Información médica',
        MedicalInformationBodyQuestions: 'Para continuar el proceso necesitamos que respondas a algunas preguntas acerca de las enfermedades o lesiones que padeces.',
        MedicalInformationBodyAnswered: 'Para continuar el proceso necesitamos los informes asistenciales de las enfermedades.',
    }

    CONSTANTS = {
        INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION: 'Resolución inicial INSS IP',
    }

    connectedCallback() {
        getNotificationDate({recordId: this.valid})
        .then(result => {
                this.showNotificationDate = !result.NotificationDateSent__c

                this.getAttachments()
                this.checkValoration()
                
                if(this.showNotificationDate) {
                    this.notifcationDate = result.NotificationDate__c
                }
            
            this.showSpinner = false
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }

    renderedCallback() {
        diseaseQuestionsAnswered({ recordId: this.valid })
        .then(result => {
            this.medicalInformationQuestionsAnsered = result
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }

    /*
    *
    *   HANDLERS
    * 
    */
    inputNotificationDateChanged(event) {
        this.notificationDateValue = event.target.value
    }

    handleReturn(event) {
        if(event.detail.fieldApiName === 'NotificationDate__c') {
            updateField({recordId: this.valid, value: 'true', type: 'checkbox', fieldApiName: 'NotificationDateSent__c'})
            .then(result => {
                this.showNotificationDate = false
                this.getAttachments()
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })
        }
    }

    handleBlockChange(event) {
        if(event.detail.block3Closed) {
            this.show2Block = true
            this.show3Block = false
        } else {
            this.show2Block = false
            this.show3Block = true
        }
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


    /*
    *
    *   GETTERSSS
    *
    */
    get pendingLink() {
        if(this.showNotificationDate) {
            return '.notificationDateArticle'

        } else {
            return '.inssResolutionArticle'
        }
    }

    get rejectedLink() {
        if(this.inssInfo.fileRejected) {
            return '.inssResolutionArticle'
        } else {
            return null
        }
    }

    get inssInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION) || false
    }


    /*
    *
    *   PRIVATE METHODS
    *
    */
    getAttachments() {
        this.showSpinner = true
        getAttachments({recordId: this.valid, notificationDateRequested: this.showNotificationDate, medicalTribunalDateRequested: false})
        .then(result => {
            this.attachmentCardsData = result;
            this.attachmentCardsData.forEach(doc => {
                if(doc.name === this.CONSTANTS.INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION && doc.fileValidated) {
                    this.yourValorationValidated = true
                }
            });
            this.checkValoration()
            this.showSpinner = false
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }


    checkValoration() {

        if(this.yourValorationValidated) {
            this.yourValorationError = false
            this.yourValorationVisible = true
            this.yourValorationPending = false
            this.yourValorationInValidation = false
            this.yourValorationAnswers = false

        } else if(this.rejectedLink !== null) {
            this.yourValorationError = true
            this.yourValorationVisible = true
            this.yourValorationPending = false
            this.yourValorationInValidation = false
            this.yourValorationAnswers = false

        } else if(this.pendingLink !== null) {

            if(this.showNotificationDate) {
                this.yourValorationError = false
                this.yourValorationVisible = true
                this.yourValorationPending = false
                this.yourValorationInValidation = false
                this.yourValorationAnswers = true

            } else {
                this.yourValorationError = false
                this.yourValorationVisible = true
                this.yourValorationPending = true
                this.yourValorationInValidation = false
                this.yourValorationAnswers = false
            }

        } else {
            this.yourValorationError = false
            this.yourValorationVisible = true
            this.yourValorationPending = false
            this.yourValorationInValidation = true
            this.yourValorationAnswers = false
        }
    }
}