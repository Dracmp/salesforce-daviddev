import getAttachmentsVisibility from '@salesforce/apex/ValDocumentsBuyerMartaController.getBlock1AttachmentsVisibility';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerMartaBlock1 extends LightningElement {

    @api valid
    attachmentCardsData = []

    showSpinner = true

    // Variables for Tu valoración screen
    yourValorationVisible = false
    yourValorationPending = false
    yourValorationInValidation = false
    yourValorationError = false
    yourValorationValidated = false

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

        DismissalLetterTitle: 'Carta de despido',
        DismissalLetterTitleError: "Error en la Carta de despido",
        DismissalLetterSubtitle: 'DOCUMENTACIÓN LABORAL',
        DismissalLetterBody: 'Para valorar si cumples los requisitos necesitamos la ',
        DismissalLetterStrong: 'carta de despido ',
        DismissalLetterBodyAfterStrong: 'que te han entregado.',
        DismissalLetterStrongError: "Error en la carta de despido:",

        EmploymentContractTitle: 'Contrato de trabajo',
        EmploymentContractTitleError: "Error en tu Contrato de trabajo",
        EmploymentContractSubtitle: 'DOCUMENTACIÓN LABORAL',
        EmploymentContractBody: 'Para poder llevar a cabo los cálculos y comprobaciones necesitamos tu ',
        EmploymentContractStrong: 'contrato de trabajo.',
        EmploymentContractStrongError: "Error en tu contrato de trabajo:",

        TerminationTitle: "Finiquito",
        TerminationTitleError: "Error en tu Finiquito",
        TerminationSubtitle: 'DOCUMENTACIÓN NECESARIA',
        TerminationBody: 'Para poder llevar a cabo los cálculos y comprobaciones necesitamos tu ',
        TerminationStrong: 'documento de finiquito.',
        TerminationStrongError: "Error en tu documento de finiquito:",

        PayrollsTitle: 'Nóminas (últ. 12 meses)',
        PayrollsTitleError: 'Error en tu Nómina',
        PayrollsSubtitle: "DOCUMENTACIÓN NECESARIA",
        PayrollsBody: "Para poder llevar a cabo los cálculos y comprobaciones necesitamos tus ",
        PayrollsStrong: 'nóminas de los últimos 12 meses. ',
        PayrollsBodyAfterStrong: '(Puedes enviar todas en el mismo archivo o por separado)',
        PayrollsBodyStrongError: "Error en tu documento de nómina:"
    }

    // DocumentTypification__c sObject Type__c picklist field values
    CONSTANTS = {
        DNI_DOCUMENT_TYPIFICATION: 'DNI',
        DISMISSAL_LETTER_DOCUMENT_TYPIFICATION: 'Carta de despido',
        EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION: 'Contrato de trabajo',
        TERMINATION_DOCUMENT_TYPIFICATION: 'Finiquito',
        PAYROLLS_DOCUMENT_TYPIFICATION: 'Nómina'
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
                        multiple: false,
                        visible: true
                    },
                    [this.CONSTANTS.DISMISSAL_LETTER_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.DismissalLetterTitle,
                        titleError: this.LABELS.DismissalLetterTitleError,
                        subtitle: this.LABELS.DismissalLetterSubtitle,
                        body: this.LABELS.DismissalLetterBody,
                        bodyStrong: this.LABELS.DismissalLetterStrong,
                        bodyAfterStrong: this.LABELS.DismissalLetterBodyAfterStrong,
                        bodyStrongError: this.LABELS.DismissalLetterBodyStrongError,
                        article: 'DismissalLetterArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false,
                        visible: true
                    },
                    [this.CONSTANTS.EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.EmploymentContractTitle,
                        titleError: this.LABELS.EmploymentContractTitleError,
                        subtitle: this.LABELS.EmploymentContractSubtitle,
                        body: this.LABELS.EmploymentContractBody,
                        bodyStrong: this.LABELS.EmploymentContractStrong,
                        bodyStrongError: this.LABELS.EmploymentContractStrongError,
                        article: 'employmentContractArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false,
                        visible: true
                    },
                    [this.CONSTANTS.TERMINATION_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.TerminationTitle,
                        titleError: this.LABELS.TerminationTitleError,
                        subtitle: this.LABELS.TerminationSubtitle,
                        body: this.LABELS.TerminationBody,
                        bodyStrong: this.LABELS.TerminationStrong,
                        bodyStrongError: this.LABELS.TerminationStrongError,
                        article: 'terminationArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false,
                        visible: true
                    },
                    [this.CONSTANTS.PAYROLLS_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.PayrollsTitle,
                        titleError: this.LABELS.PayrollsTitleError,
                        subtitle: this.LABELS.PayrollsSubtitle,
                        body: this.LABELS.PayrollsBody,
                        bodyStrong: this.LABELS.PayrollsStrong,
                        bodyafterstrong: this.LABELS.PayrollsBodyAfterStrong,
                        bodyStrongError: this.LABELS.PayrollsBodyStrongError,
                        article: 'payrollsArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: true,
                        visible: true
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
                    if(!element.fileValidated) {
                        this.yourValorationValidated = false
                    }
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

    /*
    *
    *   HANDLERS
    * 
    */
    handleOtherRegimesChanged(event) {
        getAttachmentsVisibility({valoracionid: this.valid, otherRegimesChecked: event.detail.otherregimes})
            .then(result => {

                this.attachmentCardsData = result.files;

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


    /*
    *
    *   GETTERS
    * 
    */
    get pendingLink() {
        if(this.dniInfo.fileNew) {
            return '.dniArticle'
        } else if(this.dismissalLetterInfo.fileNew) {
            return '.dismissalLetterArticle'
        } else if (this.employmentContractInfo.fileNew) {
            return '.employmentContractArticle'
        } else if (this.terminationInfo.fileNew) {
            return '.terminationArticle'
        } else if (this.payrollsInfo.fileNew) {
            return '.payrollsArticle'
        } else {
            return null
        }
    }

    get rejectedLink() {
        if(this.dniInfo.fileRejected) {
            return '.dniArticle'
        } else if(this.dismissalLetterInfo.fileRejected) {
            return '.dismissalLetterArticle'
        } else if (this.employmentContractInfo.fileRejected) {
            return '.employmentContractArticle'
        } else if (this.terminationInfo.fileRejected) {
            return '.terminationArticle'
        } else if (this.payrollsInfo.fileRejected) {
            return '.payrollsArticle'
        }  else {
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

    get dismissalLetterInfo() {
        if(this.attachmentCardsData) {
            if(this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.DISMISSAL_LETTER_DOCUMENT_TYPIFICATION)) {
                return this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.DISMISSAL_LETTER_DOCUMENT_TYPIFICATION);
            } else {
                return false;
            }
        } else {
            return false;
        }
    }

    get employmentContractInfo() {
        if(this.attachmentCardsData) {
            if(this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION)) {
                return this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION);
            } else {
                return false;
            }        } else {
            return false;
        }
    }

    get terminationInfo() {
        if(this.attachmentCardsData) {
            if(this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.TERMINATION_DOCUMENT_TYPIFICATION)) {
                return this.attachmentCardsData.find((element) => element.name === this.CONSTANTS.TERMINATION_DOCUMENT_TYPIFICATION);
            } else {
                return false;
            }        } else {
            return false
        }
    }

    get payrollsInfo() {
        if(this.attachmentCardsData) {
            if(this.attachmentCardsData.filter((element) => element.name === this.CONSTANTS.PAYROLLS_DOCUMENT_TYPIFICATION)) {
                return this.attachmentCardsData.filter((element) => element.name === this.CONSTANTS.PAYROLLS_DOCUMENT_TYPIFICATION);
            } else {
                return false;
            }        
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


    /*
    *
    *   PRIVATE METHODS
    * 
    */
    checkValoration() {

        if(this.yourValorationValidated) {
            this.yourValorationError = false
            this.yourValorationVisible = true
            this.yourValorationPending = false
            this.yourValorationInValidation = false
        
        } else if(this.allFilesNew) {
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