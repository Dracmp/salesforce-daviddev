import getAttachmentsVisibility from '@salesforce/apex/ValDocumentsBuyerMiguelController.getBlock1AttachmentsVisibility';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerMiguelBlock1 extends LightningElement {

    @api valid
    attachmentCardsData = []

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

        ParticularConditionsTitle: 'Condiciones Particulares',
        ParticularConditionsTitleError: "Error en las Condiciones Particulares",
        ParticularConditionsSubtitle: 'SEGURO DE VIDA',
        ParticularConditionsBody: 'Para valorar si cumples los requisitos necesitamos las ',
        ParticularConditionsStrong: 'condiciones particulares de tu póliza de seguros.',
        ParticularConditionsStrongError: "Error en tu documento de Condiciones particulares:",

        GeneralConditionsTitle: 'Condiciones Generales',
        GeneralConditionsTitleError: "Error en las Condiciones Generales",
        GeneralConditionsSubtitle: 'DOCUMENTACIÓN LABORAL',
        GeneralConditionsBody: 'Para valorar si cumples los requisitos necesitamos las ',
        GeneralConditionsStrong: 'condiciones generales de tu póliza de seguros.',
        GeneralConditionsStrongError: "Error en tu documento de Condiciones generales:",

        HealthQuestionnaireTitle: "Cuestionario de salud",
        HealthQuestionnaireTitleError: "Error en tu Cuestionario de salud",
        HealthQuestionnaireSubtitle: 'SEGURO DE VIDA',
        HealthQuestionnaireBody: 'Para valorar si cumples los requisitos necesitamos el ',
        HealthQuestionnaireStrong: 'cuestionario de salud ',
        HealthQuestionnaireBodyAfterStrong: 'del tomador de la póliza.',
        HealthQuestionnaireStrongError: "Error en tu documento de Cuestionario de salud:"
    }

    // DocumentTypification__c sObject Type__c picklist field values
    CONSTANTS = {
        DNI_DOCUMENT_TYPIFICATION: 'DNI',
        PARTICULAR_CONDITIONS_DOCUMENT_TYPIFICATION: 'Condiciones Particulares',
        GENERAL_CONDITIONS_DOCUMENT_TYPIFICATION: 'Condiciones Generales',
        HEALTH_QUESTIONNAIRE_DOCUMENT_TYPIFICATION: 'Cuestionario de salud'
    }

    connectedCallback() {
        getAttachmentsVisibility({ recordId: this.valid })
            .then(result => {

                const mapping = {
                    [this.CONSTANTS.DNI_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.DNITitle,
                        titleError: this.LABELS.DNITitleError,
                        subtitle: this.LABELS.DNISubtitle,
                        body: this.LABELS.DNIBody,
                        bodyStrong: this.LABELS.DNIBodyStrong,
                        bodyStrongError: this.LABELS.DNIBodyStrongError,
                        article: 'dniArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false
                    },
                    [this.CONSTANTS.PARTICULAR_CONDITIONS_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.ParticularConditionsTitle,
                        titleError: this.LABELS.ParticularConditionsTitleError,
                        subtitle: this.LABELS.ParticularConditionsSubtitle,
                        body: this.LABELS.ParticularConditionsBody,
                        bodyStrong: this.LABELS.ParticularConditionsStrong,
                        bodyStrongError: this.LABELS.ParticularConditionsStrongError,
                        article: 'particularConditionsArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false
                    },
                    [this.CONSTANTS.GENERAL_CONDITIONS_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.GeneralConditionsTitle,
                        titleError: this.LABELS.GeneralConditionsTitleError,
                        subtitle: this.LABELS.GeneralConditionsSubtitle,
                        body: this.LABELS.GeneralConditionsBody,
                        bodyStrong: this.LABELS.GeneralConditionsStrong,
                        bodyStrongError: this.LABELS.GeneralConditionsStrongError,
                        article: 'generalConditionsArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false
                    },
                    [this.CONSTANTS.HEALTH_QUESTIONNAIRE_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.HealthQuestionnaireTitle,
                        titleError: this.LABELS.HealthQuestionnaireTitleError,
                        subtitle: this.LABELS.HealthQuestionnaireSubtitle,
                        body: this.LABELS.HealthQuestionnaireBody,
                        bodyStrong: this.LABELS.HealthQuestionnaireStrong,
                        bodyAfterStrong: this.LABELS.HealthQuestionnaireBodyAfterStrong,
                        bodyStrongError: this.LABELS.HealthQuestionnaireStrongError,
                        article: 'healthQuestionnaireArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false
                    }
                };
    
                result.forEach(element => {
                    element.title = mapping[element.name].title
                    element.titleError = mapping[element.name].titleError
                    element.subtitle = mapping[element.name].subtitle
                    element.body = mapping[element.name].body
                    element.bodyStrong = mapping[element.name].bodyStrong
                    element.bodyAfterStrong = mapping[element.name].bodyAfterStrong
                    element.bodyStrongError = mapping[element.name].bodyAfterStrong
                    element.article = mapping[element.name].article
                    element.otherRegimes = mapping[element.name].otherregimes
                    element.otherRegimesValue = mapping[element.name].otherregimesvalue
                    element.multiple = mapping[element.name].multiple
                });

                this.attachmentCardsData = result;
                this.sortList()

                this.showSpinner = false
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
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })
    }

    // HANDLERS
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
        if(this.dniInfo.fileNew) {
            return '.dniArticle'
        } else if(this.particularConditionsInfo.fileNew) {
            return '.particularConditionsArticle'
        } else if (this.generalConditionsInfo.fileNew) {
            return '.generalConditionsArticle'
        } else if (this.healthQuestionnaireInfo.fileNew) {
            return '.healthQuestionnaireArticle'
        } else {
            return null
        }
    }

    get rejectedLink() {
        if(this.dniInfo.fileRejected) {
            return '.dniArticle'
        } else if(this.particularConditionsInfo.fileRejected) {
            return '.particularConditionsArticle'
        } else if (this.generalConditionsInfo.fileRejected) {
            return '.generalConditionsArticle'
        } else if (this.healthQuestionnaireInfo.fileRejected) {
            return '.healthQuestionnaireArticle'
        } else {
            return null
        }
    }

    get dniInfo() {
        if(this.attachmentCardsData) {
            return this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.DNI_DOCUMENT_TYPIFICATION);
        } else {
            return false
        }
    }

    get particularConditionsInfo() {
        if(this.attachmentCardsData) {
            if(this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.PARTICULAR_CONDITIONS_DOCUMENT_TYPIFICATION)) {
                return this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.PARTICULAR_CONDITIONS_DOCUMENT_TYPIFICATION);
            } else {
                return false;
            }
        } else {
            return false;
        }
    }

    get generalConditionsInfo() {
        if(this.attachmentCardsData) {
            if(this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.GENERAL_CONDITIONS_DOCUMENT_TYPIFICATION)) {
                return this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.GENERAL_CONDITIONS_DOCUMENT_TYPIFICATION);
            } else {
                return false;
            }        } else {
            return false;
        }
    }

    get healthQuestionnaireInfo() {
        if(this.attachmentCardsData) {
            if(this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.HEALTH_QUESTIONNAIRE_DOCUMENT_TYPIFICATION)) {
                return this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.HEALTH_QUESTIONNAIRE_DOCUMENT_TYPIFICATION);
            } else {
                return false;
            }        } else {
            return false
        }
    }


    /*
    *
    *   PRIVATE METHODS
    *
    */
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