import updateField from '@salesforce/apex/ValAttchmentFieldController.updateField';
import getAttachments from '@salesforce/apex/ValDocumentsBuyerCarolinaController.getBlock0AttachmentsVisibility';
import getMedicalTribunalDate from '@salesforce/apex/ValDocumentsBuyerCarolinaController.getMedicalTribunalDate';
import getNotificationDate from '@salesforce/apex/ValDocumentsBuyerCarolinaController.getNotificationDate';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerCarolinaBlock0 extends LightningElement {

    @api valid
    inssResolutionId

    yourValorationError = false
    yourValorationVisible = false
    yourValorationPending = false
    yourValorationInValidation = false
    yourValorationAnswers = false

    notificationDateValue
    medicalTribunalValue

    showSpinner = true
    showNotificationDate = false
    notifcationDate
    endDate
    showMedicalTribunalDate = false
    autonomousCommunity

    attachmentCardsData

    LABELS = {
        YourValorationAnswersBody: 'Necesitamos que envíes las siguientes fechas',
        YourValorationPendingBody: 'Esperando documentación',
        YourValorationInValidationBody: 'Validando documentación',
        YourValorationErrorBody: 'Error en la documentación',

        NotificationDateTitle: 'Fecha notificación',
        NotificationEnteredTitle: 'Plazo para reclamar',
        NotificationDateBody: 'Por favor, indícanos la ',
        NotificationDateBodyStrong: 'fecha de notificación de la resolución del INSS ',
        NotificationDateBodyAfterStrong: 'en la que se te modificó o retiró la Incapacidad Permanente.',
        NotificationDateSentBody: 'Según los datos que nos has proporcionado, tienes de ',
        NotificationDateSentStrong: 'plazo para reclamar ',
        NotificationDateSentAfterStrong: 'hasta el próximo ',

        MedicalTribunalTitle: 'Fecha tribunal médico',
        MedicalTribunalBody: 'Introduce la ',
        MedicalTribunalBodyStrong: 'fecha de tribunal médico ',
        MedicalTribunalBodyAfterStrong: 'de la valoración.',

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
        ICAMSStrong: 'dictamen ICAMS.',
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
                this.showNotificationDate = !result.NotificationDateSent__c
                this.autonomousCommunity = result.Opportunity__r.Account.ComunidadAutonoma__pc

                getMedicalTribunalDate({recordId: this.valid})
                .then(result => {
                    this.inssResolutionId = result.Id
                    this.showMedicalTribunalDate = !result.MedicalCommitteeSent__c
                    if(this.showNotificationDate) {
                        this.medicalTribunalValue = result.MedicalCommittee__c;
                    }
                })
                .catch(error => {
                    console.error('ERROR: ', error)
                })

                this.getAttachments()
                this.checkValoration()
                
                if(this.showNotificationDate) {
                    this.notifcationDate = result.NotificationDate__c;
                }
            
            this.showSpinner = false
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

    inputMedicalTribunalChanged(event) {
        this.medicalTribunalValue = event.target.value
    }

    handleReturn(event) {
        if(event.detail.fieldApiName === 'NotificationDate__c') {
            updateField({recordId: this.valid, value: 'true', type: 'checkbox', fieldApiName: 'NotificationDateSent__c'})
            .then(result => {
                getNotificationDate({ recordId: this.valid})
                .then(result => {
                    this.endDate = result.NotificationDate__c;
                    updateField({recordId: this.valid, value: new String(this.endDate), type: 'date', fieldApiName: 'EndDate__c'})
                    .catch(error => {
                        console.error('ERROR: ', error)
                    })
                })
                .catch(error => {
                    console.error('ERROR: ', error)
                })
                this.showNotificationDate = false
                this.getAttachments()
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })
            
        } else if(event.detail.fieldApiName === 'MedicalCommittee__c') {
            updateField({recordId: this.inssResolutionId, value: 'true', type: 'checkbox', fieldApiName: 'MedicalCommitteeSent__c'})
            .then(result => {
                this.showMedicalTribunalDate = false
                this.getAttachments()
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })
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

        } else if (this.showMedicalTribunalDate) {
            return '.medicalTribunalDateArticle'

        } else {
            if(this.inssInfo.fileNew) {
                return '.inssResolutionArticle'

            } else if(this.icamssInfo.fileNew) {
                return '.icamsArticle'

            } else {
                return null
            }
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
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION) || false
    }

    get icamssInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.ICAMS_DOCUMENT_TYPIFICATION) || false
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
        this.showSpinner = true
        getAttachments({recordId: this.valid, notificationDateRequested: this.showNotificationDate, medicalTribunalDateRequested: this.showMedicalTribunalDate})
        .then(result => {
            getNotificationDate({ recordId: this.valid})
            .then(result => {

                let date = new Date(result.NotificationDate__c)
                this.notificationDateValue = date.getDate() + '/' + (date.getMonth() + 1) + '/' + date.getFullYear();
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })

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
                    multiple: false,
                    visible: !this.showNotificationDate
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
                    visible: !this.showMedicalTribunalDate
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
                element.visible = mapping[element.name].visible

            });

            this.attachmentCardsData = result;
            this.sortList()
            this.checkValoration()
            this.showSpinner = false
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }

    checkValoration() {

        if(this.rejectedLink !== null) {
            this.yourValorationError = true
            this.yourValorationVisible = true
            this.yourValorationPending = false
            this.yourValorationInValidation = false
            this.yourValorationAnswers = false

        } else if(this.pendingLink !== null) {

            if(this.showNotificationDate || this.showMedicalTribunalDate) {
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