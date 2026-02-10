import diseaseQuestionsAnswered from '@salesforce/apex/ValDocumentsBuyerAntonioController.diseaseQuestionsAnswered';
import isIncreasePensionSent from '@salesforce/apex/ValDocumentsBuyerAntonioController.isIncreasePensionSent';
import updateIncreasePensionFields from '@salesforce/apex/ValDocumentsBuyerAntonioController.updateIncreasePensionFields';
import getBlock2Attachments from '@salesforce/apex/ValDocumentsBuyerMauricioController.getBlock2Attachments';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerMauricioBlock2 extends LightningElement {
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

    watchDocumentsVisible = false

    // Component Labels
    LABELS = {
        YourValorationCheckingBody: 'Comprobando requisitos',
        YourValorationWaitingBody: 'Esperando información',
        YourValorationInValidationBody: 'Validando documentación',
        YourValorationErrorBody: 'Error en la documentación',
        YourValorationCompletedBody: 'Documentación completada',

        AdditionalBenefitsTitle: 'Beneficios adicionales',
        AdditionalBenefitsBody: 'Tu pensión puede incrementarse si cuentas con un grado de discapacidad, dependencia, póliza de seguro de vida, etc.',
        AdditionalBenefitsBody2: 'Aunque no es obligatorio, necesitamos que adjuntes esta documentación para calcular los ',
        AdditionalBenefitsBody2Underline: 'beneficios para tu pensión',

        MedicalInformationTitle: 'Información médica',
        MedicalInformationBodyQuestions: 'Para continuar el proceso necesitamos que respondas a algunas preguntas acerca de las enfermedades o lesiones que padeces.',
        MedicalInformationBodyAnswered: 'Para continuar el proceso necesitamos los informes asistenciales de las enfermedades.',

        IncreasePensionTitle: 'Aumenta tu pensión',
        IncreasePensionSubtitle: "BENEFICIOS ADICIONALES",
        IncreasePensionBody: 'Marca las opciones que se ajusten a tu situación y haz clic en Enviar.',

        EmploymentContractTitle: 'Contrato de trabajo',
        EmploymentContractTitleError: "Error en tu Contrato de trabajo",
        EmploymentContractSubtitle: 'BENEFICIOS ADICIONALES',
        EmploymentContractBody: 'Para calcular los beneficios adicionales que te pueden corresponder por convenio necesitamos ',
        EmploymentContractStrongBody: 'tu contrato de trabajo.',
        EmploymentContractStrongError: "Error en tu contrato de trabajo:",

        IAECertificateTitle: 'Certificado IAE',
        IAECertificateTitleError: "Error en tu Certificado IAE",
        IAECertificateSubtitle: 'BENEFICIOS ADICIONALES',
        IAECertificateBody: 'Para calcular los beneficios adicionales que te pueden corresponder por convenio necesitamos ',
        IAECertificateStrongBody: 'tu Certificado IAE.',
        IAECertificateStrongError: "Error en tu Certificado IAE:",

        NominationTitle: 'Nombramiento',
        NominationTitleError: "Error en tu nombramiento",
        NominationSubtitle: 'BENEFICIOS ADICIONALES',
        NominationBody: 'Para calcular los beneficios adicionales que te pueden corresponder necesitamos ',
        NominationStrongBody: 'tu nombramiento.',
        NominationStrongError: "Error en tu nombramiento:",
        
        DisabilityResolutionTitle: 'Resolución discapacidad',
        DisabilityResolutionTitleError: "Error en tu Resolución discapacidad",
        DisabilityResolutionSubtitle: 'BENEFICIOS ADICIONALES',
        DisabilityResolutionBody: 'Para calcular los beneficios adicionales que te pueden corresponder por discapacidad necesitamos la resolución en la que se reconoce el ',
        DisabilityResolutionStrongBody: 'grado de discapacidad.',
        DisabilityResolutionStrongError: "Error en tu resolución de discapacidad:",
        
        DependencyResolutionTitle: 'Resolución dependencia',
        DependencyResolutionTitleError: "Error en tu Resolución dependencia",
        DependencyResolutionSubtitle: 'BENEFICIOS ADICIONALES',
        DependencyResolutionBody: 'Para calcular los beneficios adicionales que te pueden corresponder por dependencia necesitamos la resolución en la que se reconoce el ',
        DependencyResolutionStrongBody: 'grado de dependencia.',
        DependencyResolutionStrongError: "Error en tu resolución de dependencia:",

        LifeInsuranceTitle: 'Seguro de vida',
        LifeInsuranceTitleError: "Error en tu Seguro de vida",
        LifeInsuranceSubtitle: 'BENEFICIOS ADICIONALES',
        LifeInsuranceBody: 'Para comprobar si tienes beneficios incluídos en tu seguro de vida, necesitamos la ',
        LifeInsuranceStrongBody: 'póliza de seguro.',
        LifeInsuranceStrongError: "Error en tu seguro de vida:",

        BenefitSurchargeTitle: 'Recargo de prestaciones',
        BenefitSurchargeTitleError: "Error en Recargo de prestaciones",
        BenefitSurchargeSubtitle: 'BENEFICIOS ADICIONALES',
        BenefitSurchargeBody: 'Para calcular los beneficios adicionales que te pueden corresponder por convenio necesitamos ',
        BenefitSurchargeStrongBody: 'tu recargo de prestaciones.',
        BenefitSurchargeStrongError: "Error en tu recargo de prestaciones:",
    }

    // DocumentTypification__c sObject Type__c picklist field values
    CONSTANTS = {
        EMPLOYMENT_CONTRACT_TYPIFICATION: 'Contrato de trabajo',
        IAE_CERTIFICATE_TYPIFICATION: 'Certificado IAE',
        NOMINATION_TYPIFICATION: 'Nombramiento',
        DISABILITY_RESOLUTION_TYPIFICATION: 'Resolución discapacidad',
        DEPENDENCY_RESOLUTION_TYPIFICATION: 'Resolución dependencia',
        LIFE_INSURANCE_TYPIFICATION: 'Seguro de vida',
        BENEFIT_SURCHARGE_DOCUMENT_TYPIFICATION: 'Recargo de prestaciones',
        CIVIL_LIABILITY_INDEMNIFICATION_DOCUMENT_TYPIFICATION: 'Indemnización por responsabilidad civil',
    }

    connectedCallback() {
        isIncreasePensionSent({valId: this.valid})
            .then(result => {
                if(result.increasePensionSent) {
                    this.yourValorationWaiting = true;
                    this.medicalInformationVisible = true;
                    this.additionalBenefitsOptional = true;
                    this.hasDependence = result.hasDependency;
                    this.hasDisability = result.hasDisability;
                    this.hasLifeInsurance = result.hasLifeInsurance;

                    this.loadData();

                } else {
                    this.increasePensionVisible = true;
                    this.yourValorationCheking = true;
                    this.additionalBenefitsCheck = true;
                }

                this.show2Block = true;
                this.showSpinner = false;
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
                this.increasePensionVisible = false;
                this.loadData();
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
        if(this.employmentContractInfo.fileNew) {
            return '.employmentContractArticle'
        } else if(this.iaeCertificateInfo.fileNew) {
            return '.iaeCertificateArticle'
        } else if (this.nominationInfo.fileNew) {
            return '.nominationArticle'
        } else if (this.disabilityResolutionInfo.fileNew) {
            return '.disabilityResolutionArticle'
        } else if (this.dependencyResolutionInfo.fileNew) {
            return '.dependencyResolutionArticle'
        } else if (this.lifeInsuranceInfo.fileNew) {
            return '.lifeInsuranceArticle'
        } else if(this.benefitSurchargeInfo.fileNew) {
            return '.benefitSurchargeArticle'
        } else {
            return null
        }
    }

    get rejectedLink() {
        if(this.employmentContractInfo.fileRejected) {
            return '.employmentContractArticle'
        } else if(this.iaeCertificateInfo.fileRejected) {
            return '.iaeCertificateArticle'
        } else if (this.nominationInfo.fileRejected) {
            return '.nominationArticle'
        } else if (this.disabilityResolutionInfo.fileRejected) {
            return '.disabilityResolutionArticle'
        } else if (this.dependencyResolutionInfo.fileRejected) {
            return '.dependencyResolutionArticle'
        } else if (this.lifeInsuranceInfo.fileRejected) {
            return '.lifeInsuranceArticle'
        } else if(this.benefitSurchargeInfo.fileRejected) {
            return '.benefitSurchargeArticle'
        } else {
            return null
        }
    }

    get employmentContractInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.EMPLOYMENT_CONTRACT_TYPIFICATION) || false
    }
    
    get iaeCertificateInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.IAE_CERTIFICATE_TYPIFICATION) || false
    }

    get nominationInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.NOMINATION_TYPIFICATION) || false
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

    get benefitSurchargeInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.BENEFIT_SURCHARGE_DOCUMENT_TYPIFICATION) || false
    }
    

    /*
    *
    *   PRIVATE METHODS
    *
    */
    loadData() {
        getBlock2Attachments({recordId: this.valid, hasDisabilityChecked: this.hasDisability, hasDependencyChecked: this.hasDependence, hasLifeInsurance: this.hasLifeInsurance})
            .then(result => {

                const mapping = {
                    [this.CONSTANTS.EMPLOYMENT_CONTRACT_TYPIFICATION]: {
                        title: this.LABELS.EmploymentContractTitle,
                        titleError: this.LABELS.EmploymentContractTitleError,
                        subtitle: this.LABELS.EmploymentContractSubtitle,
                        body: this.LABELS.EmploymentContractBody,
                        bodyStrong: this.LABELS.EmploymentContractStrongBody,
                        bodyStrongError: this.LABELS.EmploymentContractStrongError,
                        article: 'employmentContractArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false,
                        medicalInformation: true,
                        additionalBenefits: false
                    },
                    [this.CONSTANTS.IAE_CERTIFICATE_TYPIFICATION]: {
                        title: this.LABELS.IAECertificateTitle,
                        titleError: this.LABELS.IAECertificateTitleError,
                        subtitle: this.LABELS.IAECertificateSubtitle,
                        body: this.LABELS.IAECertificateBody,
                        bodyStrong: this.LABELS.IAECertificateStrongBody,
                        bodyStrongError: this.LABELS.IAECertificateStrongError,
                        article: 'iaeCertificateArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false,
                        medicalInformation: true,
                        additionalBenefits: false
                    },
                    [this.CONSTANTS.NOMINATION_TYPIFICATION]: {
                        title: this.LABELS.NominationTitle,
                        titleError: this.LABELS.NominationTitleError,
                        subtitle: this.LABELS.NominationSubtitle,
                        body: this.LABELS.NominationBody,
                        bodyStrong: this.LABELS.NominationStrongBody,
                        bodyStrongError: this.LABELS.NominationStrongError,
                        article: 'nominationArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false,
                        medicalInformation: true,
                        additionalBenefits: false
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
                        medicalInformation: false,
                        additionalBenefits: true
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
                        medicalInformation: false,
                        additionalBenefits: true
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
                        medicalInformation: false,
                        additionalBenefits: true
                    },
                    [this.CONSTANTS.BENEFIT_SURCHARGE_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.BenefitSurchargeTitle,
                        titleError: this.LABELS.BenefitSurchargeTitleError,
                        subtitle: this.LABELS.BenefitSurchargeSubtitle,
                        body: this.LABELS.BenefitSurchargeBody,
                        bodyStrong: this.LABELS.BenefitSurchargeStrongBody,
                        bodyStrongError: this.LABELS.BenefitSurchargeStrongError,
                        article: 'benefitSurchargeArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false,
                        medicalInformation: false,
                        additionalBenefits: true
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
                    element.medicalInformation = mapping[element.name].medicalInformation
                    element.additionalBenefits = mapping[element.name].additionalBenefits
                    if(!element.fileValidated) {
                        this.yourValorationValidated = false
                    }
                });

                this.attachmentCardsData = result;
                this.sortList()

                if(this.increasePensionVisible) {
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