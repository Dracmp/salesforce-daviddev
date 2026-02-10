import { api, LightningElement } from 'lwc';
import getBlock2AttachmentsVisibility from '@salesforce/apex/valDocumentsBuyerMontseController.getBlock2Attachments';
import isIncreasePensionSent from '@salesforce/apex/valDocumentsBuyerMontseController.isIncreasePensionSent';
import updateIncreasePensionFields from '@salesforce/apex/valDocumentsBuyerMontseController.updateIncreasePensionFields';
import diseaseQuestionsAnswered from '@salesforce/apex/valDocumentsBuyerMontseController.diseaseQuestionsAnswered';
import documentTypification from '@salesforce/apex/valDocumentsBuyerMontseController.documentTypification';

export default class ValDocumentsBuyerMontseBlock2 extends LightningElement {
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
    yourValorationLaboral = false

    // Variables for Beneficios adicionales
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

    laboralAnswered = false

    showAttachment = false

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

    mapping = {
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
            visible: true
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
            visible: true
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
            visible: true
        }
    };   

    connectedCallback() {

        getBlock2AttachmentsVisibility({recordId: this.valid, hasDisability: false, hasDependency: false, hasLifeInsurance: false, workedAfterPension: true})
        .then(result => {  

            this.yourValorationValidated = true;          
            result.forEach(element => {
                element.title = this.mapping[element.name].title
                element.titleError = this.mapping[element.name].titleError
                element.subtitle = this.mapping[element.name].subtitle
                element.body = this.mapping[element.name].body
                element.bodyStrong = this.mapping[element.name].bodyStrong
                element.bodyStrongError = this.mapping[element.name].bodyStrongError
                element.article = this.mapping[element.name].article
                element.otherRegimes = this.mapping[element.name].otherregimes
                element.otherRegimesValue = this.mapping[element.name].otherregimesvalue
                element.multiple = this.mapping[element.name].multiple
                element.visible = this.mapping[element.name].visible 
                if(!element.fileValidated) {
                    this.yourValorationValidated = false;
                } 
            });

            if(result.length == 2 & !this.yourValorationValidated) this.yourValorationLaboral = true;

            if(this.yourValorationValidated){

                this.yourValorationValidated = false; 
                isIncreasePensionSent({valId: this.valid})
                .then(result => {

                    if(result.IncreasePensionSent__c) {
                        this.hasDependence = result.HasDependency__c
                        this.hasDisability = result.HasDisability__c
                        this.hasLifeInsurance = result.HasLifeInsurance__c
                    
                        this.medicalInformationVisible = true;

                        if(this.hasDisability || this.hasDependence || this.hasLifeInsurance){
                            this.additionalBenefitsOptional = true;        
                            this.loadData();                              
                        }   
                    } else {                
                        this.increasePensionVisible = true;
                    }   

                })
                .catch(error => {
                    console.error('ERROR: ', error)
                });

            }else{
                this.attachmentCardsData = result;
                this.sortList();
            }
            
            this.show2Block = true;
            this.showSpinner = false;       
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
   
    }

    renderedCallback() {
        diseaseQuestionsAnswered({ recordId: this.valid})
        .then(result => {
            this.medicalInformationQuestionsAnsered = result
            documentTypification({ recordId: this.valid})
            .then(result => {
                this.existDocument = result.exist                 
                this.validDocument = result.status
                this.checkValoration() 

            })
            .catch(error => {
                console.error('ERROR: ', error)
            })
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
            this.medicalInformationVisible = true

            if(this.hasDisability || this.hasDependence || this.hasLifeInsurance){
                this.additionalBenefitsOptional = true;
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

    /*
    *
    *   PRIVATE METHOD
    * 
    */
    checkValoration() {

        if(this.increasePensionVisible) {
            this.yourValorationWaiting = false;
            this.yourValorationValidated = false;
            this.yourValorationCheking = true;
        } else {
            this.yourValorationCheking = false;
            if(this.yourValorationValidated) {
                this.yourValorationWaiting = false
                this.yourValorationInValidation = false
                this.yourValorationError = false
            } else if(this.rejectedLink !== null) {
                this.yourValorationValidated = false;
                this.yourValorationWaiting = false
                this.yourValorationInValidation = false
                this.yourValorationError = true
            } else if(this.pendingLink !== null) {
                this.yourValorationValidated = false;
                this.yourValorationInValidation = false
                this.yourValorationError = false
                this.yourValorationWaiting = true
            } else if(this.yourValorationLaboral || (!this.validDocument && this.existDocument)){
                this.yourValorationError = false
                this.yourValorationWaiting = false
                this.yourValorationValidated = false;
                this.yourValorationInValidation = true
            } else{
                this.yourValorationError = false
                this.yourValorationInValidation = false
                this.yourValorationValidated = false;
                this.yourValorationWaiting = true
            } 
        }
    }

    loadData() {
        getBlock2AttachmentsVisibility({recordId: this.valid, hasDisability: this.hasDisability, hasDependency: this.hasDependence, hasLifeInsurance: this.hasLifeInsurance, workedAfterPension: false})
        .then(result => {             

            this.yourValorationValidated = true;
            result.forEach(element => {
                element.title = this.mapping[element.name].title
                element.titleError = this.mapping[element.name].titleError
                element.subtitle = this.mapping[element.name].subtitle
                element.body = this.mapping[element.name].body
                element.bodyStrong = this.mapping[element.name].bodyStrong
                element.bodyStrongError = this.mapping[element.name].bodyStrongError
                element.article = this.mapping[element.name].article
                element.otherRegimes = this.mapping[element.name].otherregimes
                element.otherRegimesValue = this.mapping[element.name].otherregimesvalue
                element.multiple = this.mapping[element.name].multiple
                element.visible = this.mapping[element.name].visible
                if(!element.fileValidated) {
                    this.yourValorationValidated = false;
                }
            });                      
            
            if(!this.existDocument || (this.existDocument && !this.validDocument)) this.yourValorationValidated = false;

            this.attachmentCardsData = result;   
            this.sortList();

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