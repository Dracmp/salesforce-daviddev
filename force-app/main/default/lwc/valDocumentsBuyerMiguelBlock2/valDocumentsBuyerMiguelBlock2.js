import diseaseQuestionsAnswered from '@salesforce/apex/ValDocumentsBuyerAntonioController.diseaseQuestionsAnswered';
import getAttachments from '@salesforce/apex/ValDocumentsBuyerMiguelController.getBlock2AttachmentsVisibility';
import getFields from '@salesforce/apex/ValDocumentsBuyerMiguelController.isLossCauseSent';
import updateIncapacityDocumentType from '@salesforce/apex/ValDocumentsBuyerMiguelController.updateIncapacityDocumentType';
import updateLossCauseFields from '@salesforce/apex/ValDocumentsBuyerMiguelController.updateLossCauseFields';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerMiguelBlock2 extends LightningElement {
    @api valid

    showSpinner = true
    show2Block = true
    show3Block = false

    medicalInformationQuestionsAnsered = false

    attachmentCardsData

    // Variables for Tu valoración screen
    yourValorationCheking = false
    yourValorationWaiting = false
    yourValorationInValidation = false
    yourValorationError = false
    yourValorationValidated = false

    // Variables for Aumenta tu pension screen
    lossCauseVisible = false
    lossCauseSpinner = false
    incapacity = false
    deathCertificate = false

    // Variables for Resolución INSS o Siniestro screen
    inssResolution = false
    judgment = false
    inssResolutionVisible = false
    judgmentVisible = false

    watchDocumentsVisible = false

    // Component Labels
    LABELS = {
        YourValorationCheckingBody: 'Comprobando requisitos',
        YourValorationWaitingBody: 'Esperando información',
        YourValorationInValidationBody: 'Validando documentación',
        YourValorationErrorBody: 'Error en la documentación',
        YourValorationCompletedBody: 'Documentación completada',

        LossCauseTitle: 'Causa de Siniestro',
        LossCauseSubtitle: "DOCUMENTACIÓN LABORAL",
        LossCauseBody: 'Marca la causa del siniestro.',

        SelectDocumentTitle: 'Resolución o sentencia de IP',
        SelectDocumentSubtitle: "DOCUMENTACIÓN LABORAL",
        SelectDocumentBody: 'Para valorar si cumples los requisitos necesitamos la ',
        SelectDocumentBodyStrong1: 'resolución o sentencia  ',
        SelectDocumentBodyAfterStrong: 'en la que se te reconoce una ',
        SelectDocumentBodyStrong2: 'Incapacidad Permanente.',

        MedicalInformationTitle: 'Información médica',
        MedicalInformationBodyQuestions: 'Para continuar el proceso necesitamos que respondas a algunas preguntas acerca de las enfermedades o lesiones que padeces.',
        MedicalInformationBodyAnswered: 'Para continuar el proceso necesitamos los informes asistenciales de las enfermedades.',

        INSSResolutionTitle: 'Resolución INSS',
        INSSResolutionTitleError: "Error en tu Resolución INSS",
        INSSResolutionSubtitle: 'SEGURO DE VIDA',
        INSSResolutionBody: 'Para valorar si se cumplen los requisitos necesitamos tu ',
        INSSResolutionStrongBody: 'resolución INSS.',
        INSSResolutionStrongError: "Error en tu resolución INSS:",

        JudgmentTitle: 'Sentencia',
        JudgmentTitleError: "Error en Sentencia",
        JudgmentSubtitle: 'SEGURO DE VIDA',
        JudgmentBody: 'Para valorar si se cumplen los requisitos necesitamos tu ',
        JudgmentStrongBody: 'sentencia.',
        JudgmentStrongError: "Error en tu sentencia:",

        DeathCertificateTitle: 'Certificado de defunción',
        DeathCertificateTitleError: "Error en el Certificado de Defunción",
        DeathCertificateSubtitle: 'SEGURO DE VIDA',
        DeathCertificateBody: 'Para valorar si se cumplen los requisitos necesitamos el ',
        DeathCertificateStrongBody: 'certificado de defunción ',
        DeathCertificateBodyAfterStrong: 'del tomador de la póliza.',
        DeathCertificateStrongError: "Error en el certificado de defunción:",
    }

    // DocumentTypification__c sObject Type__c picklist field values
    CONSTANTS = {
        INSS_RESOLUTION_DOCUMENT_TYPIFICATION: 'Resolución INSS',
        JUDGMENT_DOCUMENT_TYPIFICATION: 'Sentencia',
        DEATH_CERTIFICATE_DOCUMENT_TYPIFICATION: 'Certificado de defunción',

        INSS_RESOLUTION_INCAPACITY_DOCUMENT: 'Resolución INSS',
        JUDGMENT_INCAPACITY_DOCUMENT: 'Sentencia'
    }

    connectedCallback() {
        getFields({ recordId: this.valid })
        .then(result => {
            this.incapacity = result.Incapacity__c
            this.deathCertificate = result.DeathCertificate__c
            this.inssResolutionVisible = result.PermanentIncapacityDocument__c == this.CONSTANTS.INSS_RESOLUTION_INCAPACITY_DOCUMENT
            this.judgmentVisible = result.PermanentIncapacityDocument__c == this.CONSTANTS.JUDGMENT_INCAPACITY_DOCUMENT


            if(result.LossCauseSent__c) {
                this.loadData()
                this.lossCauseVisible = false

            } else {
                this.lossCauseVisible = true
            }
            this.showSpinner = false
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }

    renderedCallback() {
        diseaseQuestionsAnswered({ recordId: this.valid})
        .then(result => {
            this.medicalInformationQuestionsAnsered = result
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }

    /*
    *
    *   HANDLE METHODS
    * 
    */
    handleSendingLossCauseClick(event) {
        this.lossCauseSpinner = true

        updateLossCauseFields({ recordId: this.valid, incapacity: this.incapacity, deathCertificate: this.deathCertificate })
        .then(result => {
            this.loadData()
            this.lossCauseVisible = false
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }

    handleDisabilityChange(event) {
        this.incapacity = event.target.checked
        this.deathCertificate = !event.target.checked
    }

    handleDeathChange(event) {
        this.deathCertificate = event.target.checked
        this.incapacity = !event.target.checked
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

    handleInssResolutionChange(event) {
        this.inssResolution = event.target.checked
        this.judgment = !event.target.checked
    }

    handleJudgmentChange(event) {
        this.judgment = event.target.checked
        this.inssResolution = !event.target.checked
    }

    handleSendingIncapacityDocumentClick(event) {
        this.inssResolutionVisible = this.inssResolution
        this.judgmentVisible = this.judgment

        this.showSpinner = true
        updateIncapacityDocumentType({ recordId: this.valid, inssResolution: this.inssResolution, judgment: this.judgment })
        .then(result => {
            this.loadData()
            this.showSpinner = false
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


    /*
    *
    *   GETTERS
    * 
    */
    get pendingLink() {
        if(this.inssResolutionVisible && this.inssResolutionInfo.fileNew) {
            return '.inssResolutionArticle'
        } else if(this.judgmentVisible && this.judgmentInfo.fileNew) {
            return '.judgmentArticle'
        } else if (this.deathCertificateInfo.fileNew) {
            return '.deathCertificateArticle'
        } else {
            return null
        }
    }

    get rejectedLink() {
        if(this.inssResolutionVisible && this.inssResolutionInfo.fileRejected) {
            return '.inssResolutionArticle'
        } else if(this.judgmentVisible && this.judgmentInfo.fileRejected) {
            return '.judgmentArticle'
        } else if (this.deathCertificateInfo.fileRejected) {
            return '.deathCertificateArticle'
        } else {
            return null
        }
    }

    get inssResolutionInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.INSS_RESOLUTION_DOCUMENT_TYPIFICATION) || false
        } else {
            return false;
        }
    }
    
    get judgmentInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.JUDGMENT_DOCUMENT_TYPIFICATION) || false
        } else {
            return false;
        }
    }

    get deathCertificateInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.DEATH_CERTIFICATE_DOCUMENT_TYPIFICATION)|| false
        } else {
            return false;
        }
    }

    get inssOrJudgmentSelected() {
        return this.inssResolutionVisible || this.judgmentVisible
    }

    /*
    *
    *   PRIVATE METHODS
    *
    */
    checkValoration() {
        if((this.lossCauseVisible || !this.inssOrJudgmentSelected) && !this.deathCertificate) {
            this.yourValorationCheking = true
            this.yourValorationWaiting = false;

        } else {
            this.yourValorationCheking = false;
            if(this.yourValorationValidated) {
                this.yourValorationCheking = false
                this.yourValorationWaiting = false
                this.yourValorationInValidation = false
                this.yourValorationError = false

            } else if(this.rejectedLink !== null) {
                this.yourValorationWaiting = false
                this.yourValorationInValidation = false
                this.yourValorationError = true

            } else if(this.pendingLink !== null) {
                this.yourValorationWaiting = true
                this.yourValorationInValidation = false
                this.yourValorationError = false
            }
             else {
                this.yourValorationWaiting = false
                this.yourValorationInValidation = true
                this.yourValorationError = false
            }
        }
    }

    loadData() {
        getAttachments({ recordId: this.valid })
        .then(result => {

            const mapping = {
                [this.CONSTANTS.INSS_RESOLUTION_DOCUMENT_TYPIFICATION]: {
                    title: this.LABELS.INSSResolutionTitle,
                    titleError: this.LABELS.INSSResolutionTitleError,
                    subtitle: this.LABELS.INSSResolutionSubtitle,
                    body: this.LABELS.INSSResolutionBody,
                    bodyStrong: this.LABELS.INSSResolutionStrongBody,
                    bodyStrongError: this.LABELS.INSSResolutionStrongError,
                    article: 'inssResolutionArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    incapacityDoc: true,
                    deathCertificateDoc: false,
                    visible: this.inssResolutionVisible
                },
                [this.CONSTANTS.JUDGMENT_DOCUMENT_TYPIFICATION]: {
                    title: this.LABELS.JudgmentTitle,
                    titleError: this.LABELS.JudgmentTitleError,
                    subtitle: this.LABELS.JudgmentSubtitle,
                    body: this.LABELS.JudgmentBody,
                    bodyStrong: this.LABELS.JudgmentStrongBody,
                    bodyStrongError: this.LABELS.JudgmentStrongError,
                    article: 'judgmentArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    incapacityDoc: true,
                    deathCertificateDoc: false,
                    visible: this.judgmentVisible
                },
                [this.CONSTANTS.DEATH_CERTIFICATE_DOCUMENT_TYPIFICATION]: {
                    title: this.LABELS.DeathCertificateTitle,
                    titleError: this.LABELS.DeathCertificateTitleError,
                    subtitle: this.LABELS.DeathCertificateSubtitle,
                    body: this.LABELS.DeathCertificateBody,
                    bodyStrong: this.LABELS.DeathCertificateStrongBody,
                    bodyAfterStrong: this.LABELS.DeathCertificateBodyAfterStrong,
                    bodyStrongError: this.LABELS.DeathCertificateStrongError,
                    article: 'deathCertificateArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    incapacityDoc: false,
                    deathCertificateDoc: true,
                    visible: this.deathCertificate
                }
            };

            this.yourValorationValidated = true
            result.forEach(element => {
                element.title = mapping[element.name].title
                element.titleError = mapping[element.name].titleError
                element.subtitle = mapping[element.name].subtitle
                element.body = mapping[element.name].body
                element.bodyStrong = mapping[element.name].bodyStrong
                element.bodyAfterStrong = mapping[element.name].bodyAfterStrong
                element.bodyStrongError = mapping[element.name].bodyStrongError
                element.article = mapping[element.name].article
                element.otherRegimes = mapping[element.name].otherregimes
                element.otherRegimesValue = mapping[element.name].otherregimesvalue
                element.multiple = mapping[element.name].multiple
                element.incapacityDoc = mapping[element.name].incapacityDoc
                element.deathCertificateDoc = mapping[element.name].deathCertificateDoc
                element.visible = mapping[element.name].visible
                if(!element.fileValidated && element.visible) {
                    this.yourValorationValidated = false
                }
            });

            this.attachmentCardsData = result
            this.sortList()
            this.checkValoration()
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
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