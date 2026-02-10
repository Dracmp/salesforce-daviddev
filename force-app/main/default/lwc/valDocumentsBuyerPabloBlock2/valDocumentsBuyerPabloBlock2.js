import getBlock2AttachmentsVisibility from '@salesforce/apex/ValDocumentsBuyerPabloController.getBlock2Attachments';
import isIncreasePensionSent from '@salesforce/apex/ValDocumentsBuyerPabloController.isIncreasePensionSent';
import updateIncreasePensionFields from '@salesforce/apex/ValDocumentsBuyerAntonioController.updateIncreasePensionFields';
import getINSSResolutionByValoration from '@salesforce/apex/ValDocumentsBuyerPabloController.getINSSResolutionByValoration';
import { api, LightningElement } from 'lwc';
import updatePensionFields from '@salesforce/apex/ValDocumentsBuyerPabloController.updatePensionFields';
import diseaseQuestionsAnswered from '@salesforce/apex/ValDocumentsBuyerAntonioController.diseaseQuestionsAnswered';

export default class ValDocumentsBuyerAntonioBlock1 extends LightningElement {
    @api valid

    showSpinner = true
    show2Block = false
    show3Block = false

    attachmentCardsData

    // Variables for Tu valoración screen
    yourValorationCheking = false
    yourValorationWaiting = false
    yourValorationInValidation = false
    yourValorationError = false
    yourValorationValidated = false

    // Variables for Beneficios adicionales
    additionalBenefitsCheck = false
    additionalBenefitsOptional = false

    // Variables for Información médica
    medicalInformationVisible = false
    medicalInformationQuestionsAnsered = false

    // Variables for Aumenta tu pension screen
    increasePensionVisible = false
    increasePensionSpinner = false
    sendingIncreasePensionAvailable = false
    hasDisability = false
    hasDependence = false
    hasLifeInsurance = false

    // Variables for Trabajó tras pensión screen
    workedAfterVisible = false
    workedAfter = false

    watchDocumentsVisible = false

    // Component Labels
    LABELS = {
        YourValorationCheckingBody: 'Comprobando requisitos',
        YourValorationWaitingBody: 'Esperando información',
        YourValorationInValidationBody: 'Validando documentación',
        YourValorationErrorBody: 'Error en la documentación',
        YourValorationCompletedBody: 'Documentación completada',

        AdditionalBenefitsTitle: 'Beneficios adicionales',
        AdditionalBenefitsBody: 'Tu pensión puede incrementarse si cuentas con un grado de discapacidad, dependencia, pó1iza de seguro de vida, etc.',
        AdditionalBenefitsBody2: 'Aunque no es obligatorio, necesitamos que adjuntes esta documentación para calcular los ',
        AdditionalBenefitsBody2Underline: 'beneficios para tu pensión',

        MedicalInformationTitle: 'Información médica',
        MedicalInformationBodyQuestions: 'Para continuar el proceso necesitamos que respondas a algunas preguntas acerca de las enfermedades o lesiones que padeces.',
        MedicalInformationBodyAnswered: 'Para continuar el proceso necesitamos los informes asistenciales de las enfermedades.',

        IncreasePensionTitle: 'Aumenta tu pensión',
        IncreasePensionSubtitle: "BENEFICIOS ADICIONALES",
        IncreasePensionBody: 'Marca las opciones que se ajusten a tu situación y haz clic en Enviar.',

        LaboralLiveTitle: 'Vida laboral',
        LaboralLiveTitleError: "Error en tu vida laboral",
        LaboralLiveSubtitle: 'DOCUMENTACIÓN LABORAL',
        LaboralLiveBody: 'Para valorar si cumples los requisitos necesitamos tu ',
        LaboralLiveStrong: 'documento de vida laboral.',
        LaboralLiveStrongError: "Error en tu vida laboral:",
        LaboralLiveLink: 'https://portal.seg-social.gob.es/wps/portal/importass/importass/Categorias/Vida+laboral+e+informes/Informes+sobre+tu+situacion+laboral/Informe+de+tu+vida+laboral',
        LaboralLiveLinkText: 'PUEDES DESCARGARLA AQUÍ',

        ContributionBasesTitle: 'Bases de Cotización',
        ContributionBasesTitleError: "Error en tus bases de cotización",
        ContributionBasesSubtitle: 'DOCUMENTACIÓN LABORAL',
        ContributionBasesBody: 'Para calcular la pensión necesitamos que adjuntes tus ',
        ContributionBasesStrong: 'bases de cotización.',
        ContributionBasesStrongError: "Error en tus bases de cotización:",
        ContributionBasesLink: 'https://portal.seg-social.gob.es/wps/portal/importass/importass/Categorias/Vida+laboral+e+informes/Informes+de+tus+cotizaciones/Informe+de+bases+de+cotizacion',
        ContributionBasesLinkText: 'PUEDES DESCARGARLAS AQUÍ',

        DisabilityResolutionTitle: 'Resolución discapacidad',
        DisabilityResolutionTitleError: "Error en tu Resolución de discapacidad",
        DisabilityResolutionSubtitle: 'BENEFICIOS ADICIONALES',
        DisabilityResolutionBody: 'Para calcular los beneficios adicionales que te pueden corresponder por discapacidad necesitamos la resolución en la que se te reconoce el ',
        DisabilityResolutionStrongBody: 'grado de discapacidad.',
        DisabilityResolutionStrongError: "Error en tu resolución de discapacidad:",
        
        DependencyResolutionTitle: 'Resolución dependencia',
        DependencyResolutionTitleError: "Error en tu Resolución de dependencia",
        DependencyResolutionSubtitle: 'BENEFICIOS ADICIONALES',
        DependencyResolutionBody: 'Para calcular los beneficios adicionales que te pueden corresponder por dependencia necesitamos la resolución en la que se reconoce el ',
        DependencyResolutionStrongBody: 'grado de dependencia.',
        DependencyResolutionStrongError: "Error en tu resolución de dependencia:",

        LifeInsuranceTitle: 'Seguro de vida',
        LifeInsuranceTitleError: "Error en tu Seguro de vida",
        LifeInsuranceSubtitle: 'BENEFICIOS ADICIONALES',
        LifeInsuranceBody: 'Para comprobar si tienes beneficios incluídos en tu seguro de vida, necesitamos la ',
        LifeInsuranceStrongBody: 'póliza de seguro.',
        LifeInsuranceStrongError: "Error en tu seguro de vida:"
    }

    // DocumentTypification__c sObject Type__c picklist field values
    CONSTANTS = {
        LABORAL_LIVE_DOCUMENT_TYPIFICATIOND: 'Vida Laboral',
        CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION: 'Bases de Cotización',
        DISABILITY_RESOLUTION_TYPIFICATION: 'Resolución discapacidad',
        DEPENDENCY_RESOLUTION_TYPIFICATION: 'Resolución dependencia',
        LIFE_INSURANCE_TYPIFICATION: 'Seguro de vida'
    }

    connectedCallback() {
        isIncreasePensionSent({valId: this.valid})
        .then(result => {
            if(result.IncreasePensionSent__c) {
                this.hasDependence = result.HasDependency__c
                this.hasDisability = result.HasDisability__c
                this.hasLifeInsurance = result.HasLifeInsurance__c

            } else {
                this.increasePensionVisible = true
                this.additionalBenefitsCheck = true
            }

            getINSSResolutionByValoration({ recordId: this.valid })
            .then(result => {
                if(result) {
                    this.workedAfterVisible = !result.WorkedAfterPensionSent__c
                    this.workedAfter = result.WorkedAfterPension__c
                } else {
                    this.workedAfterVisible = false
                    this.workedAfter = false
                }

                if(this.questionsAnswered) {
                    this.yourValorationWaiting = true
                    this.medicalInformationVisible = true
                    this.additionalBenefitsOptional = true
                    this.loadData()
                } else {
                    this.checkValoration()
                }
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })

            this.show2Block = true
            this.showSpinner = false
        })
        .catch(error => {
            console.error('ERROR: ', error)
        });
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
    handleSendingIncreasePensionClick(event) {
        updateIncreasePensionFields({valId: this.valid, hasDisabilityChecked: this.hasDisability, hasDependencyChecked: this.hasDependence, hasLifeInsurance: this.hasLifeInsurance})
        .then(result => {
            this.increasePensionVisible = false
            if(this.questionsAnswered) {
                this.showSpinner = true
                this.loadData()
                this.showSpinner = false
            }
        })
        .catch(error => {
            console.error('ERROR: ', error);
        })
    }

    handleDisabilityChange(event) {
        this.hasDisability = event.target.checked
    }

    handleDependenceChange(event) {
        this.hasDependence = event.target.checked
    }

    handleLifeInsurance(event) {
        this.hasLifeInsurance = event.target.checked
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

    handlePensionChange(event) {
        this.workedAfter = event.target.checked
    }

    handleSendingWorkedAfterClick(event) {
        updatePensionFields({ recordId: this.valid, value: this.workedAfter })
        .then(result => {
            this.workedAfterVisible = false
            if(this.questionsAnswered) {
                this.showSpinner = true
                this.loadData()
                this.showSpinner = false
            }
        })
        .catch(error => {
            console.error('ERROR: ', error);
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
        if(this.laboralLifeInfo.fileNew) {
            return '.laboralLiveArticle'
        } else if (this.contributionBasesDoc.fileNew) {
            return '.contributionBasesArticle'
        } else if (this.disabilityResolutionInfo.fileNew) {
            return '.disabilityResolutionArticle'
        } else if (this.dependencyResolutionInfo.fileNew) {
            return '.dependencyResolutionArticle'
        } else if (this.lifeInsuranceInfo.fileNew) {
            return '.lifeInsuranceArticle'
        } else {
            return null
        }
    }

    get rejectedLink() {
        if(this.laboralLifeInfo.fileRejected) {
            return '.laboralLiveArticle'
        } else if(this.contributionBasesDoc.fileRejected) {
            return '.contributionBasesArticle'
        } else if (this.disabilityResolutionInfo.fileRejected) {
            return '.disabilityResolutionArticle'
        } else if (this.dependencyResolutionInfo.fileRejected) {
            return '.dependencyResolutionArticle'
        } else if (this.lifeInsuranceInfo.fileRejected) {
            return '.lifeInsuranceArticle'
        } else {
            return null
        }
    }

    get laboralLifeInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.LABORAL_LIVE_DOCUMENT_TYPIFICATIOND) || false
    }

    get contributionBasesDoc() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION) || false
    }

    get disabilityResolutionInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.DISABILITY_RESOLUTION_TYPIFICATION) || false
    }

    get dependencyResolutionInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.DEPENDENCY_RESOLUTION_TYPIFICATION) || false
    }

    get lifeInsuranceInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.LIFE_INSURANCE_TYPIFICATION) || false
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

    get questionsAnswered() {
        return !this.increasePensionVisible && !this.workedAfterVisible
    }

    /*
    *
    *   PRIVATE METHOD
    * 
    */
    checkValoration() {
        if(this.increasePensionVisible || this.workedAfterVisible) {
            this.yourValorationCheking = true
            this.yourValorationWaiting = false;
            this.additionalBenefitsCheck = true;
            this.additionalBenefitsOptional = false;

        } else {
            this.yourValorationCheking = false;
            if(this.yourValorationValidated) {
                this.yourValorationCheking = false
                this.yourValorationWaiting = false
                this.yourValorationInValidation = false
                this.yourValorationError = false

            } else if(this.rejectedLink !== null) {
                this.yourValorationCheking = false
                this.yourValorationWaiting = false
                this.yourValorationInValidation = false
                this.yourValorationError = true

            } else if(this.pendingLink !== null) {
                this.yourValorationCheking = false
                this.yourValorationWaiting = true
                this.yourValorationInValidation = false
                this.yourValorationError = false
            }
            else {
                this.yourValorationCheking = false
                this.yourValorationWaiting = false
                this.yourValorationInValidation = true
                this.yourValorationError = false
            }
            this.medicalInformationVisible = true
            this.additionalBenefitsCheck = false
            this.additionalBenefitsOptional = true
        }
    }

    loadData() {
        getBlock2AttachmentsVisibility({recordId: this.valid, hasDisability: this.hasDisability, hasDependency: this.hasDependence, hasLifeInsurance: this.hasLifeInsurance, workedAfterPension: this.workedAfter})
        .then(result => {

            const mapping = {
                [this.CONSTANTS.LABORAL_LIVE_DOCUMENT_TYPIFICATIOND]: {
                    title: this.LABELS.LaboralLiveTitle,
                    titleError: this.LABELS.LaboralLiveTitleError,
                    subtitle: this.LABELS.LaboralLiveSubtitle,
                    body: this.LABELS.LaboralLiveBody,
                    bodyStrong: this.LABELS.LaboralLiveStrong,
                    bodyStrongError: this.LABELS.LaboralLiveStrongError,
                    article: 'laboralLiveArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    link: this.LABELS.LaboralLiveLink,
                    linkText: this.LABELS.LaboralLiveLinkText,
                    visible: true
                },
                [this.CONSTANTS.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION]: {
                    title: this.LABELS.ContributionBasesTitle,
                    titleError: this.LABELS.ContributionBasesTitleError,
                    subtitle: this.LABELS.ContributionBasesSubtitle,
                    body: this.LABELS.ContributionBasesBody,
                    bodyStrong: this.LABELS.ContributionBasesStrong,
                    bodyStrongError: this.LABELS.ContributionBasesStrongError,
                    article: 'contributionBasesArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    link: this.LABELS.ContributionBasesLink,
                    linkText: this.LABELS.ContributionBasesLinkText,
                    visible: true
                },
                [this.CONSTANTS.DISABILITY_RESOLUTION_TYPIFICATION]: {
                    title: this.LABELS.DisabilityResolutionTitle,
                    titleError: this.LABELS.DisabilityResolutionTitleError,
                    subtitle: this.LABELS.DisabilityResolutionSubtitle,
                    body: this.LABELS.DisabilityResolutionBody,
                    bodyStrong: this.LABELS.DisabilityResolutionStrongBody,
                    bodyStrongError: this.LABELS.DisabilityResolutionStrongError,
                    article: 'disabilityResolutionArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    visible: this.hasDisability
                },
                [this.CONSTANTS.DEPENDENCY_RESOLUTION_TYPIFICATION]: {
                    title: this.LABELS.DependencyResolutionTitle,
                    titleError: this.LABELS.DependencyResolutionTitleError,
                    subtitle: this.LABELS.DependencyResolutionSubtitle,
                    body: this.LABELS.DependencyResolutionBody,
                    bodyStrong: this.LABELS.DependencyResolutionStrongBody,
                    bodyStrongError: this.LABELS.DependencyResolutionStrongError,
                    article: 'dependencyResolutionArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    visible: this.hasDependence
                },
                [this.CONSTANTS.LIFE_INSURANCE_TYPIFICATION]: {
                    title: this.LABELS.LifeInsuranceTitle,
                    titleError: this.LABELS.LifeInsuranceTitleError,
                    subtitle: this.LABELS.LifeInsuranceSubtitle,
                    body: this.LABELS.LifeInsuranceBody,
                    bodyStrong: this.LABELS.LifeInsuranceStrongBody,
                    bodyStrongError: this.LABELS.LifeInsuranceStrongError,
                    article: 'lifeInsuranceArticle',
                    otherregimes: false,
                    otherregimesvalue: this.otherRegimes,
                    multiple: false,
                    visible: this.hasLifeInsurance
                }
            };

            this.yourValorationValidated = true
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
                if(!element.fileValidated) {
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