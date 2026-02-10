import getAttachmentsVisibility from '@salesforce/apex/ValDocumentsBuyerAlfredoController.getBlock1AttachmentsVisibility';
import getChildrenNumber from '@salesforce/apex/ValDocumentsBuyerAlfredoController.getChildrenNumber';
import updateIncapacityDocumentType from '@salesforce/apex/ValDocumentsBuyerAlfredoController.updateIncapacityDocumentType';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerAlfredoBlock1 extends LightningElement {

    @api valid
    attachmentCardsData

    showSpinner = true

    // Variables for Tu valoración screen
    yourValorationVisible = false
    yourValorationPending = false
    yourValorationInValidation = false
    yourValorationError = false
    yourValorationValidated = false

    // Variables for Número de hijos screen
    childrenNumberVisible = false

    // Variables for INSS o Sentencia screen
    inssResolution = false
    judgment = false
    inssResolutionVisible = false
    judgmentVisible = false

    watchDocumentsVisible = false

    // Component Labels
    LABELS = {
        YourValorationPendingBody: 'Esperando documentación',
        YourValorationInValidationBody: 'Validando documentación',
        YourValorationErrorBody: 'Error en la documentación',
        YourValorationCompletedBody: 'Documentación completada',

        DNITitle: "Adjunta tu DNI",
        DNITitleError: "Error en tu DNI",
        DNISubtitle: "IDENTIFICACIÓN NECESARIA",
        DNIBody: "Por motivos de seguridad y para asegurar la privacidad y la propiedad de los datos que has proporcionado, necesitamos que adjuntes ",
        DNIBodyStrong: "fotografía de tu DNI (parte frontal)",
        DNIBodyStrongError: "Error en el DNI:",

        ChildrenNumberTitle: 'Número de hijos',
        ChildrenNumberBody: 'Introduce el ',
        ChildrenNumberBodyStrong: 'número de hijos ',

        FamilyBookTitle: 'Libro de familia',
        FamilyBookTitleError: 'Error en tu Libro de familia',
        FamilyBookSubtitle: "DOCUMENTACIÓN NECESARIA",
        FamilyBookBody: "Para continuar con el proceso necesitamos que adjuntes una copia de tu ",
        FamilyBookStrong: "libro de familia. ",
        FamilyBookBodyStrongError: "Error en tu documento de libro de familia:",

        SelectDocumentTitle: 'Resolución o sentencia de IP/JUBI/VIUDEDAD',
        SelectDocumentSubtitle: "DOCUMENTACIÓN NECESARIA",
        SelectDocumentBody: 'Para valorar si cumples los requisitos necesitamos la ',
        SelectDocumentStrong1: 'resolución (o sentencia) ',
        SelectDocumentBodyAfterStrong: 'en la que se te reconoce una pensión de ',
        SelectDocumentStrong2: 'ncapacidad Permanente, Jubilación o Viudedad.',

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
    }

    // DocumentTypification__c sObject Type__c picklist field values
    CONSTANTS = {
        DNI_DOCUMENT_TYPIFICATION: 'DNI',
        FAMILY_BOOK_DOCUMENT_TYPIFICATION: 'Libro de familia',
        INSS_RESOLUTION_DOCUMENT_TYPIFICATION: 'Resolución INSS',
        JUDGMENT_DOCUMENT_TYPIFICATION: 'Sentencia',

        INSS_RESOLUTION_INCAPACITY_DOCUMENT: 'Resolución INSS',
        JUDGMENT_INCAPACITY_DOCUMENT: 'Sentencia'
    }

    connectedCallback() {
        getChildrenNumber({ recordId: this.valid})
        .then(result => {
            if(result.ChildrenNumber__c) {
                this.childrenNumberVisible = false
            } else {
                this.childrenNumberVisible = true
            }

            this.inssResolutionVisible = result.PermanentIncapacityDocument__c == this.CONSTANTS.INSS_RESOLUTION_INCAPACITY_DOCUMENT
            this.judgmentVisible = result.PermanentIncapacityDocument__c == this.CONSTANTS.JUDGMENT_INCAPACITY_DOCUMENT

            this.loadData()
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

    handleReturn(event) {
        console.log('RETURNED')
        this.childrenNumberVisible = false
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


    /*
    *
    *   GETTERS
    * 
    */
    get pendingLink() {
        if(this.dniInfo.fileNew) {
            return '.dniArticle'
        } else if(this.familyBookInfo.fileNew && !this.childrenNumberVisible) {
            return '.familyBookArticle'
        } else if (this.inssResolutionInfo.fileNew && this.inssOrJudgmentSelected) {
            return '.inssResolutionArticle'
        } else if (this.judgmentInfo.fileNew && this.inssOrJudgmentSelected) {
            return '.judgmentArticle'
        } else {
            return null
        }
    }

    get rejectedLink() {
        if(this.dniInfo.fileRejected) {
            return '.dniArticle'
        } else if(this.familyBookInfo.fileRejected && !this.childrenNumberVisible) {
            return '.familyBookArticle'
        } else if (this.inssResolutionInfo.fileRejected && this.inssOrJudgmentSelected) {
            return '.inssResolutionArticle'
        } else if (this.judgmentInfo.fileRejected && this.inssOrJudgmentSelected) {
            return '.judgmentArticle'
        } else {
            return null
        }
    }

    get dniInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.DNI_DOCUMENT_TYPIFICATION) || false
        } else {
            return false
        }
    }

    get familyBookInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.FAMILY_BOOK_DOCUMENT_TYPIFICATION) || false
        } else {
            return false
        }
    }

    get inssResolutionInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.INSS_RESOLUTION_DOCUMENT_TYPIFICATION) || false
        } else {
            return false
        }
    }

    get judgmentInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.JUDGMENT_DOCUMENT_TYPIFICATION) || false
        } else {
            return false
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
    loadData() {
        getAttachmentsVisibility({recordId: this.valid, otherRegimesChecked: false})
        .then(result => {

            const mapping = {
                [this.CONSTANTS.DNI_DOCUMENT_TYPIFICATION]: {
                    title: this.LABELS.DNITitle,
                    titleError: this.LABELS.DNITitleError,
                    subtitle: this.LABELS.DNISubtitle,
                    body: this.LABELS.DNIBody,
                    bodyStrong: this.LABELS.DNIStrongBody,
                    bodyStrongError: this.LABELS.DNIBodyStrongError,
                    article: 'dniArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    visible: true
                },
                [this.CONSTANTS.FAMILY_BOOK_DOCUMENT_TYPIFICATION]: {
                    title: this.LABELS.FamilyBookTitle,
                    titleError: this.LABELS.FamilyBookTitleError,
                    subtitle: this.LABELS.FamilyBookSubtitle,
                    body: this.LABELS.FamilyBookBody,
                    bodyStrong: this.LABELS.FamilyBookStrong,
                    bodyStrongError: this.LABELS.FamilyBookBodyStrongError,
                    article: 'familyBookArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    visible: true
                },
                [this.CONSTANTS.INSS_RESOLUTION_DOCUMENT_TYPIFICATION]: {
                    title: this.LABELS.INSSResolutionTitle,
                    titleError: this.LABELS.INSSResolutionTitleError,
                    subtitle: this.LABELS.INSSResolutionSubtitle,
                    body: this.LABELS.INSSResolutionBody,
                    bodyStrong: this.LABELS.INSSResolutionStrongBody,
                    bodyAfterStrong: this.LABELS.INSSResolutionBodyAfterStrong,
                    bodyStrongError: this.LABELS.INSSResolutionStrongError,
                    article: 'inssResolutionArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    visible: this.inssResolutionVisible
                },
                [this.CONSTANTS.JUDGMENT_DOCUMENT_TYPIFICATION]: {
                    title: this.LABELS.JudgmentTitle,
                    titleError: this.LABELS.JudgmentTitleError,
                    subtitle: this.LABELS.JudgmentSubtitle,
                    body: this.LABELS.JudgmentBody,
                    bodyStrong: this.LABELS.JudgmentStrongBody,
                    bodyAfterStrong: this.LABELS.JudgmentBodyAfterStrong,
                    bodyStrongError: this.LABELS.JudgmentStrongError,
                    article: 'judgmentArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    visible: this.judgmentVisible
                }
            };

            this.yourValorationValidated = true;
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
                element.visible = mapping[element.name].visible
                if(!element.fileValidated && element.visible) {
                    this.yourValorationValidated = false
                }
            });

            this.attachmentCardsData = result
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
        
        } else{

            if(this.pendingLink === null) {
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
    }
}