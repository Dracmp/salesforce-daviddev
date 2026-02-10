import getAttachmentsVisibility from '@salesforce/apex/ValDocumentsBuyerMauricioController.getBlock1Attachments';
import getValoracionAccidentDate from '@salesforce/apex/ValDocumentsBuyerMauricioController.getValoracionAccidentDate';
import updateOtherRegimes from '@salesforce/apex/ValDocumentsBuyerMauricioController.updateOtherRegimes';
import getOtherRegimes from '@salesforce/apex/ValDocumentsBuyerMauricioController.getOtherRegimes';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerMauricioBlock1 extends LightningElement {

    @api valid
    attachmentCardsData

    showSpinner = true

    // Variables for Tu valoración screen
    yourValorationVisible = false
    yourValorationPending = false
    yourValorationInValidation = false
    yourValorationError = false
    yourValorationAnswers = false

    showAccidentDate = false

    otherRegimes = false

    watchDocumentsVisible = false

    // Component Labels
    LABELS = {
        YourValorationPendingBody: 'Esperando documentación',
        YourValorationInValidationBody: 'Validando documentación',
        YourValorationErrorBody: 'Error en la documentación',
        YourValorationAnswersBody: 'Necesitamos que envíes las siguientes fechas',
        
        AccidentDateTitle: 'Fecha de accidente',
        AccidentDateBody: "Por favor, indícanos la fecha en la que sufriste el accidente de trabajo",

        DNITitle: "Adjunta tu DNI",
        DNITitleError: "Error en tu DNI",
        DNISubtitle: "IDENTIFICACIÓN NECESARIA",
        DNIBody: "Por motivos de seguridad y para asegurar la privacidad y la propiedad de los datos que has proporcionado, necesitamos que adjuntes ",
        DNIBodyStrong: "fotografía de tu DNI (parte frontal)",
        DNIBodyStrongError: "Error en el DNI:",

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

        ProvidedServicesTitle: "Certificación Servicios Prestados",
        ProvidedServicesTitleError: "Error en tu Certificación de Servicios Prestados",
        ProvidedServicesSubtitle: 'DOCUMENTACIÓN NECESARIA',
        ProvidedServicesBody: 'Para valorar si cumples los requisitos necesitamos tu ',
        ProvidedServicesStrong: 'Certificación de Servicios Prestados.',
        ProvidedServicesStrongError: "Error en tu Certificación de Servicios Prestados:",

        LeaveReportTitle: 'Parte de Baja',
        LeaveReportTitleError: 'Error en tu parte de baja',
        LeaveReportSubtitle: "DOCUMENTACIÓN NECESARIA",
        LeaveReportBody: "Para continuar con tu valoración necesitamos que adjuntes tu ",
        LeaveReportStrong: 'parte de baja médica.',
        LeaveReportBodyStrongError: "Error en tu parte de baja:",

        UnemployementResolutionTitle: 'Resolución Paro',
        UnemployementResolutionTitleError: 'Error en tu resolución de paro',
        UnemployementResolutionSubtitle: "DOCUMENTACIÓN NECESARIA",
        UnemployementResolutionBody: "Para continuar con tu valoración necesitamos que adjuntes tu ",
        UnemployementResolutionStrong: 'resolución de paro.',
        UnemployementResolutionBodyStrongError: "Error en tu resolución de paro:",

        PayrollsTitle: 'Nóminas últimos 12 meses',
        PayrollsTitleError: 'Error en tus nóminas',
        PayrollsSubtitle: "DOCUMENTACIÓN NECESARIA",
        PayrollsBody: "Para poder llevar a cabo los cálculos y comprobaciones necesitamos ",
        PayrollsStrong: 'tus nóminas de los últimos 12 meses ',
        PayrollsAfterStrong: ' (Puedes enviar todas en el mismo archivo o por separado).',
        PayrollsBodyError: "necesitamos que lo envíes de nuevo para poder continuar",
        PayrollsBodyStrongError: "Tu nómina no es legible, "
    }

    // DocumentTypification__c sObject Type__c picklist field values
    CONSTANTS = {
        DNI_DOCUMENT_TYPIFICATION: 'DNI',
        LABORAL_LIVE_DOCUMENT_TYPIFICATION: 'Vida Laboral',
        CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION: 'Bases de Cotización',
        PROVIDED_SERVICES_DOCUMENT_TYPIFICATION: 'Certificado Servicios Prestados',
        LEAVE_REPORT_DOCUMENT_TYPIFICATION: 'Parte Baja',
        UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION: 'Resolución Paro',
        PAYROLLS_DOCUMENT_TYPIFICATION: 'Nómina'
    }

    connectedCallback() {
        getValoracionAccidentDate({ recordId: this.valid })
        .then(result => {
            if(result.AccidentDate__c) {
                getOtherRegimes({recordId: this.valid})
                .then(result => {
                    this.otherRegimes = result
                    this.showAccidentDate = false
                    this.getAttachments()
                })
                .catch(error => {
                    console.error('ERROR: ', error)
                })

            } else {
                this.showAccidentDate = true
                this.showSpinner = false
            }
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
        this.otherRegimes = event.detail.otherregimes
        updateOtherRegimes({recordId: this.valid, otherRegimes: this.otherRegimes})
        .catch(error => {
            console.error('ERROR: ', error)
        })
        this.getAttachments()
    }

    handleReturn(event) {
        if(event.detail.fieldApiName === 'AccidentDate__c') {
            this.showAccidentDate = false
        }
        this.getAttachments()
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
        } else if(this.providedServicesInfo.fileNew) {
            return '.providedServicesArticle'
        } else if (this.laboralLiveInfo.fileNew) {
            return '.laboralLiveArticle'
        } else if (this.contributionBasesInfo.fileNew) {
            return '.contributionBasesArticle'
        } else if (this.leaveReportInfo.fileNew) {
            return '.leaveReportArticle'
        } else if (this.unemployementResolutionInfo.fileNew) {
            return '.unemployementResolutionArticle'
        } else {
            return null
        }
    }

    get rejectedLink() {
        if(this.dniInfo.fileRejected) {
            return '.dniArticle'
        } else if(this.providedServicesInfo.fileRejected) {
            return '.providedServicesArticle'
        } else if (this.laboralLiveInfo.fileRejected) {
            return '.laboralLiveArticle'
        } else if (this.contributionBasesInfo.fileRejected) {
            return '.contributionBasesArticle'
        } else if (this.leaveReportInfo.fileRejected) {
            return '.leaveReportArticle'
        } else if (this.unemployementResolutionInfo.fileRejected) {
            return '.unemployementResolutionArticle'
        } else {
            return null
        }
    }

    get dniInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.DNI_DOCUMENT_TYPIFICATION) || false
    }

    get laboralLiveInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.LABORAL_LIVE_DOCUMENT_TYPIFICATION) || false
    }

    get contributionBasesInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION) || false
    }

    get providedServicesInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.PROVIDED_SERVICES_DOCUMENT_TYPIFICATION) || false
    }

    get payrollsInfo() {
        return this.attachmentCardsData?.filter((element) => element.name === this.CONSTANTS.PAYROLLS_DOCUMENT_TYPIFICATION) || []
    }

    get leaveReportInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.LEAVE_REPORT_DOCUMENT_TYPIFICATION) || false
    }

    get unemployementResolutionInfo() {
        return this.attachmentCardsData?.find((element) => element.name === this.CONSTANTS.UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION) || false
    }


    /*
    *
    *   PRIVATE METHODS
    * 
    */
    getAttachments() {
        getAttachmentsVisibility({ recordId: this.valid, otherRegimesChecked: this.otherRegimes })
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
                    [this.CONSTANTS.PROVIDED_SERVICES_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.ProvidedServicesTitle,
                        titleError: this.LABELS.ProvidedServicesTitleError,
                        subtitle: this.LABELS.ProvidedServicesSubtitle,
                        body: this.LABELS.ProvidedServicesBody,
                        bodyStrong: this.LABELS.ProvidedServicesStrong,
                        bodyStrongError: this.LABELS.ProvidedServicesStrongError,
                        article: 'providedServicesArticle',
                        otherregimes: true,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false,
                        visible: true
                    },
                    [this.CONSTANTS.LABORAL_LIVE_DOCUMENT_TYPIFICATION]: {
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
                        visible: true,
                        link: this.LABELS.LaboralLiveLink,
                        linkText: this.LABELS.LaboralLiveLinkText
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
                        visible: true,
                        link: this.LABELS.ContributionBasesLink,
                        linkText: this.LABELS.ContributionBasesLinkText
                    },
                    [this.CONSTANTS.PAYROLLS_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.PayrollsTitle,
                        titleError: this.LABELS.PayrollsTitleError,
                        subtitle: this.LABELS.PayrollsSubtitle,
                        body: this.LABELS.PayrollsBody,
                        bodyStrong: this.LABELS.PayrollsStrong,
                        bodyAfterStrong: this.LABELS.PayrollsAfterStrong,
                        bodyStrongError: this.LABELS.PayrollsBodyStrongError,
                        article: 'payrollsArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: true,
                        visible: true
                    },
                    [this.CONSTANTS.LEAVE_REPORT_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.LeaveReportTitle,
                        titleError: this.LABELS.LeaveReportTitleError,
                        subtitle: this.LABELS.LeaveReportSubtitle,
                        body: this.LABELS.LeaveReportBody,
                        bodyStrong: this.LABELS.LeaveReportStrong,
                        bodyStrongError: this.LABELS.LeaveReportBodyStrongError,
                        article: 'leaveReportArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false,
                        visible: true
                    },
                    [this.CONSTANTS.UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION]: {
                        title: this.LABELS.UnemployementResolutionTitle,
                        titleError: this.LABELS.UnemployementResolutionTitleError,
                        subtitle: this.LABELS.UnemployementResolutionSubtitle,
                        body: this.LABELS.UnemployementResolutionBody,
                        bodyStrong: this.LABELS.UnemployementResolutionStrong,
                        bodyStrongError: this.LABELS.UnemployementResolutionBodyStrongError,
                        article: 'unemployementResolutionArticle',
                        otherregimes: false,
                        otherregimesvalue: this.otherRegimes,
                        multiple: false,
                        visible: true
                    },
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
                    element.link = mapping[element.name].link
                    element.linkText = mapping[element.name].linkText
                });

                this.attachmentCardsData = result
                console.log('ATTACHMENTS: ', this.attachmentCardsData)
                this.sortList()
                this.checkValoration()
                this.showSpinner = false
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })
    }

    checkValoration() {
        if(!this.showAccidentDate) {
            if(this.pendingLink === null) {
                this.yourValorationVisible = false
                for(const doc in this.attachmentCardsData) {
                    if(this.attachmentCardsData[doc].fileInValidation) {
                        this.yourValorationVisible = true
                        this.yourValorationInValidation = true
                    }
                }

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
        } else {
            this.yourValorationError = false
            this.yourValorationVisible = true
            this.yourValorationPending = false
            this.yourValorationInValidation = false
            this.yourValorationAnswers = true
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