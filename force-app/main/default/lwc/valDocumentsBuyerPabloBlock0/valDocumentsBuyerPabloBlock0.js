import getAttachments from '@salesforce/apex/ValDocumentsBuyerCarolinaController.getBlock0AttachmentsVisibility';
import createINSS from '@salesforce/apex/ValDocumentsBuyerPabloController.createINSSResolution';
import getNotificationDate from '@salesforce/apex/ValDocumentsBuyerCarolinaController.getNotificationDate';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerPabloBlock0 extends LightningElement {

    @api valid

    yourValorationError = false
    yourValorationVisible = false
    yourValorationPending = false
    yourValorationInValidation = false

    showSpinner = true

    attachmentCardsData
    autonomousCommunity

    LABELS = {
        YourValorationPendingBody: 'Esperando documentación',
        YourValorationInValidationBody: 'Validando documentación',
        YourValorationErrorBody: 'Error en la documentación',

        INSSReportTitle: 'Resolución inicial INSS IP',
        INSSReportTitleError: "Error en tu Resolución inicial INSS IP",
        INSSReportSubtitle: 'DOCUMENTACIÓN LABORAL',
        INSSReportBody: 'Para valorar si cumples los requisitos necesitamos la resolución en la que se te reconoció el actual ',
        INSSReportStrong: 'grado de incapacidad permanente.',
        INSSReportStrongError: "Error en tu resolución inicial INSS IP:",

        ICAMSTitle: 'Dictamen ICAMS (CAT)',
        ICAMSTitleError: "Error en tu Dictamen ICAMS (CAT)",
        ICAMSSubtitle: 'DOCUMENTACIÓN LABORAL',
        ICAMSBody: 'Para valorar si cumples los requisitos, necesitamos tu ',
        ICAMSStrong: 'dictamen del ICAMS en Cataluña.',
        ICAMSStrongError: "Error en tu dictamen ICAMS (CAT):",

        SynthesisReportTitle: 'Informe síntesis',
        SynthesisReportTitleError: "Error en tu Informe síntesis",
        SynthesisReportSubtitle: 'DOCUMENTACIÓN LABORAL',
        SynthesisReportBody: 'Para valorar si cumples los requisitos necesitamos tu ',
        SynthesisReportStrong: 'informe de síntesis',
        SynthesisReportStrongError: "Error en tu informe de síntesis:"
    }

    CONSTANTS = {
        INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION: 'Resolución inicial INSS IP',
        ICAMS_DOCUMENT_TYPIFICATION: 'Informe síntesis / Dictamen ICAMS (CAT)'
    }

    connectedCallback() {

        getNotificationDate({recordId: this.valid})
        .then(result => {
            this.autonomousCommunity = result.Opportunity__r.Account.ComunidadAutonoma__pc

            this.getAttachments();
            this.checkValoration();
            this.createINSS();         
            this.showSpinner = false
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
        this.getAttachments()
    }

    createINSS(){
        createINSS({recordId: this.valid})
        .then(result => {
            console.log(result);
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
        if(this.inssInfo.fileNew) {
            return '.inssResolutionArticle'
        } else if(this.icamssInfo.fileNew) {
            return '.icamsArticle'
        } else {
            return null
        }
    }

    get rejectedLink() {
        if(this.inssInfo.fileRejected) {
            return '.inssResolutionArticle'
        } else if(this.icamssInfo.fileRejected) {
            return '.icamsArticle'
        } else {
            return null
        }
    }

    get inssInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION);
        } else {
            return false
        }
    }

    get icamssInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.ICAMS_DOCUMENT_TYPIFICATION);
        } else {
            return false
        }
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

    get icamsAttachment () {
        return this.autonomousCommunity == '09'
    }


    /*
    *
    *   PRIVATE METHODS
    *
    */
    getAttachments() {
        getAttachments({ recordId: this.valid, notificationDateRequested: false, medicalTribunalDateRequested: false })
        .then(result => {

            const mapping = {
                [this.CONSTANTS.INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION]: {
                    title: this.LABELS.INSSReportTitle,
                    titleError: this.LABELS.INSSReportTitleError,
                    subtitle: this.LABELS.INSSReportSubtitle,
                    body: this.LABELS.INSSReportBody,
                    bodyStrong: this.LABELS.INSSReportStrong,
                    bodyStrongError: this.LABELS.INSSReportStrongError,
                    article: 'inssResolutionArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false
                },
                [this.CONSTANTS.ICAMS_DOCUMENT_TYPIFICATION]: {
                    title: this.icamsAttachment ? this.LABELS.ICAMSTitle : this.LABELS.SynthesisReportTitle,
                    titleError: this.icamsAttachment ? this.LABELS.ICAMSTitleError : this.LABELS.SynthesisReportTitleError,
                    subtitle: this.icamsAttachment ? this.LABELS.ICAMSSubtitle : this.LABELS.SynthesisReportSubtitle,
                    body: this.icamsAttachment ? this.LABELS.ICAMSBody : this.LABELS.SynthesisReportBody,
                    bodyStrong: this.icamsAttachment ? this.LABELS.ICAMSStrong : this.LABELS.SynthesisReportStrong,
                    bodyStrongError: this.icamsAttachment ? this.LABELS.ICAMSStrongError : this.LABELS.SynthesisReportStrongError,
                    article: 'icamsArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                }
            };

            result.forEach(element => {
                element.title = mapping[element.name].title
                element.titleError = mapping[element.name].titleError
                element.subtitle = mapping[element.name].subtitle
                element.body = mapping[element.name].body
                element.bodyStrong = mapping[element.name].bodyStrong
                element.bodyStrongError = mapping[element.name].bodyStrongError
                element.article = mapping[element.name].article
                element.otherRegimes = mapping[element.name].otherregimes
                element.otherRegimesValue = mapping[element.name].otherregimesvalue
                element.multiple = mapping[element.name].multiple
            });

            this.attachmentCardsData = result
            this.sortList()
            this.checkValoration()
            this.showSpinner = false
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }

    checkValoration() {
        if(this.allFilesNew) {
            this.yourValorationVisible = false
        } else if(this.rejectedLink !== null) {
            this.yourValorationError = true
            this.yourValorationVisible = true
            this.yourValorationPending = false
            this.yourValorationInValidation = false
            this.yourValorationAnswers = false

        } else if(this.pendingLink !== null) {
            this.yourValorationError = false
            this.yourValorationVisible = true
            this.yourValorationPending = true
            this.yourValorationInValidation = false
            this.yourValorationAnswers = false
            

        } else {
            this.yourValorationError = false
            this.yourValorationVisible = true
            this.yourValorationPending = false
            this.yourValorationInValidation = true
            this.yourValorationAnswers = false
        }
    }

    sortList() {
        this.attachmentCardsData.sort((a, b) => {
            if (a.fileRejected && !b.fileRejected) {
                return -1
            } else if (!a.fileRejected && b.fileRejected) {
                return 1
            } else if (a.fileNew && !b.fileNew) {
                return -1
            } else if (!a.fileNew && b.fileNew) {
                return 1
            } else if (a.fileInValidation && !b.fileInValidation) {
                return -1
            } else if (!a.fileInValidation && b.fileInValidation) {
                return 1
            } else if (a.fileValidated && !b.fileValidated) {
                return -1
            } else if (!a.fileValidated && b.fileValidated) {
                return 1
            }
            return 0
        });
    }
}