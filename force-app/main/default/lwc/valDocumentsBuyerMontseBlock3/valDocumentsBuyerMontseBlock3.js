import diseaseQuestionsAnswered from '@salesforce/apex/valDocumentsBuyerMontseController.diseaseQuestionsAnswered';
import getValorationDiseases from '@salesforce/apex/valDocumentsBuyerMontseController.getValorationDiseases';
import isIncreasePensionSent from '@salesforce/apex/valDocumentsBuyerMontseController.isIncreasePensionSent';
import getDiseaseInformation from '@salesforce/apex/ValDocumentDiseaseController.getDiseaseInformation';
import { api, LightningElement } from 'lwc';

export default class ValDocumentsBuyerMontseBlock3 extends LightningElement {

    @api
    valid;

    showDiseaseSpinner = true
    answeredQuestions = false
    showQuestions = false
    showQuestionsEnding = false

    diseaseList
    diseaseAttachmentsList = {diseases: {}}
    questionDisease
    fieldUpdated

    screenInformation;
    attachmentCardsData;
    diseasesNumber = 0;

    addDiseaseClicked = false

    // Variables for Tu valoración screen
    yourValorationWaitingInformation = false;
    yourValorationPendingInformation = false;
    yourValorationPending = true
    yourValorationInValidation = false;
    yourValorationError = false;
    yourValorationValidated = false

    pendingLink
    errorLink

    sendingAvailable = false;
    watchDocumentsVisible = false;

    hasDependence = false;
    hasDisability = false;
    hasLifeInsurance = false;
    additionalBenefitsCheck = false;   

    LABELS = {}; 

    // DocumentTypification__c sObject Type__c picklist field values
    CONSTANTS = {
        DIAGNOSTIC_DATE_FIELD: 'DiagnosisDate__c',
        LIMITATION_FIELD: 'Limitation__c',
        LAST_VISIT_FIELD: 'Last_Visit__c',
        NEXT_VISIT_FIELD: 'Next_Visit__c',
        TREATMENT_FIELD: 'Treatments__c'
    }

    connectedCallback() {
        this.renderLabels();
        getValorationDiseases({ valId: this.valid })
        .then(result => {
            this.diseaseList = result;
            this.showDiseaseSpinner = false;

               isIncreasePensionSent({valId: this.valid})
                .then(result => {
                    if(result.IncreasePensionSent__c) {
                        this.hasDependence = result.HasDependency__c
                        this.hasDisability = result.HasDisability__c
                        this.hasLifeInsurance = result.HasLifeInsurance__c                   

                        if(this.hasDisability || this.hasDependence || this.hasLifeInsurance){
                            this.additionalBenefitsCheck = true;                  
                        }
                    } 
                                  
                })
                .catch(error => {
                    console.error('ERROR: ', error)
                });
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }

    renderedCallback() {
        diseaseQuestionsAnswered({ recordId: this.valid })
        .then(result => {
            this.answeredQuestions = result;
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
    handleQuestions(event) {
        this.questionDisease = event.detail.disease;
        getDiseaseInformation({recordId: this.questionDisease.Id})
        .then(result => {
            this.disease = result;
            if(this.disease.QuestionsAnswered__c) {
                this.showQuestions = false
                this.showQuestionsEnding = true
            } else {
                this.renderLabels();
                for (let label in this.LABELS) {
                    this.LABELS[label] = this.LABELS[label].replace('{disease.Name}', this.questionDisease.Disease__r.Name)
                }     
                this.showQuestionsEnding = false
                this.showQuestions = true
                this.fieldUpdated = false
            }   
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })  
    }

    handleReturnAnswer(event) {
        this.fieldUpdated = event.detail.fieldApiName;

        if(this.updatedTreatment) {
            this.showQuestionsEnding = true
        }
    }

    handleAdditionBenefitsClick(event) {
        this.dispatchEvent(new CustomEvent('blockchange', {detail: {block3Closed: true}}))
    }

    handleReturnDocuments(event) {

        event.detail.docList.forEach(doc => {
            if((doc.fileValidated && doc.assistencialReport) || this.yourValorationValidated) {
                this.yourValorationValidated = true
                this.yourValorationWaitingInformation = false
                this.yourValorationPendingInformation = false
                this.yourValorationPending = false
                this.yourValorationInValidation = false
                this.yourValorationError = false                
            } else {
                if(doc.fileRejected || this.yourValorationError) {
                    this.yourValorationWaitingInformation = false
                    this.yourValorationPendingInformation = false
                    this.yourValorationPending = false
                    this.yourValorationInValidation = false
                    this.yourValorationError = true
                    if(!this.errorLink) {
                        this.errorLink = event.detail.id
                    }
                } else if (doc.fileInValidation || this.yourValorationInValidation) {
                    this.yourValorationWaitingInformation = false
                    this.yourValorationPendingInformation = false
                    this.yourValorationPending = false
                    this.yourValorationInValidation = true
                    this.yourValorationError = false
                } else if((!doc.fileInValidation && !doc.fileRejected) || this.yourValorationPending) {
                    this.yourValorationWaitingInformation = false
                    this.yourValorationPendingInformation = false
                    this.yourValorationPending = true
                    this.yourValorationInValidation = false
                    this.yourValorationError = false
                    if(!this.pendingLink) {
                        this.pendingLink = event.detail.id
                    }
                } 
            }
        });
    }

    handleQuestionsEndingClick(event) {
        this.showQuestions = false
    }

    travelToPendingCard(event) {
        console.log('PENDING LINK: ', this.pendingLink)
        const scrollElement = this.template.querySelector(`.${this.pendingLink}`)
        if (scrollElement) {
            scrollElement.scrollIntoView({ behavior: 'smooth' })
        }
    }

    travelToErrorCard(event) {
        const scrollElement = this.template.querySelector(`.${this.errorLink}`)
        if (scrollElement) {
            scrollElement.scrollIntoView({ behavior: 'smooth' })
        }
    }

    handleAddDiseaseClick(event) {
        this.addDiseaseClicked = true
    }

    handleDiseaseAdded(event) {
        this.showDiseaseSpinner = true
        getValorationDiseases({ valId: this.valid })
        .then(result => {
            this.diseaseList = result
            this.addDiseaseClicked = false
            this.showDiseaseSpinner = false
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
    get showAddDisease() {
        if(this.diseaseList) {
            return this.diseaseList.length < 3
        } else {
            return false
        }
    }

    get updatedDiagnosticDate() {
        return this.fieldUpdated === this.CONSTANTS.DIAGNOSTIC_DATE_FIELD
    }

    get updatedLimitation() {
        return this.fieldUpdated === this.CONSTANTS.LIMITATION_FIELD
    }

    get updatedLastVisit() {
        return this.fieldUpdated === this.CONSTANTS.LAST_VISIT_FIELD
    }

    get updatedNextVisit() {
        return this.fieldUpdated === this.CONSTANTS.NEXT_VISIT_FIELD
    }

    get updatedTreatment() {
        return this.fieldUpdated === this.CONSTANTS.TREATMENT_FIELD
    }

    renderLabels(){
        this.LABELS = {
            YourValorationWaitingInformationBody: 'Esperando información',
            YourValorationPendingInformationBody: 'Falta información',
            YourValorationPendingBody: 'Falta documentación',
            YourValorationInValidationBody: 'Revisando documentación',
            YourValorationErrorBody: 'Error en la documentación',
            YourValorationCompletedBody: 'Documentación completada',
    
            MedicalInformationTitle: 'Información médica',
            MedicalInformationBody: 'Para continuar el proceso necesitamos ',
            MedicalInformationBody2: 'que respondas a algunas preguntas acerca de las enfermedades o lesiones  ',
            MedicalInformationBody3: 'que padeces.',
    
            AdditionalBenefitsTitle: 'Beneficios adicionales',
    
            DiagnosticDateTitle: '¿Cuándo se te diagnosticó {disease.Name}?',
            DiagnosticDateBody: 'Indica la fecha en la que recibiste el ',
            DiagnosticDateStrong: 'primer diagnóstico ',
            DiagnosticDateBodyAfterStrong: 'de esta enfermedad o lesión.',
    
            LimitationTitle: '¿De qué manera te limita tu {disease.Name}?',
            LimitationBody: 'Describe brevemente las ',
            LimitationStrong: 'limitaciones ',
            LimitationBodyAfterStrong: 'que te ocasiona esta enfermedad o lesión.',
    
            LastVisitTitle: '¿Cuándo tuviste la última visita con el especialista?',
            LastVisitBody: 'Indica la fecha de tu ',
            LastVisitStrong: 'última visita ',
            LastVisitBodyAfterStrong: 'al especialista por tu {disease.Name}.',
    
            NextVisitTitle: '¿Cuándo tienes la próxima visita con el especialista?',
            NextVisitBody: 'Indica la fecha de tu ',
            NextVisitStrong: 'próxima visita ',
            NextVisitBodyAfterStrong: 'al especialista por tu {disease.Name}.',
            NoNextVisitText: 'No tengo fecha para nueva visita.',
    
            TreatmentTitle: 'Qué tratamientos has recibido para tu {disease.Name}?',
            TreatmentBody: 'Describe los tratamientos a los que te has sometido para tratar esta patología.',
            TreatmentPlaceholder: 'Explica aquí tus tratamientos...',
    
            QuestionsEndingTitle: 'Cuestionario sobre {disease.Name} finalizado',
            QuestionsEndingBody: 'Ya puedes adjuntar un informe médico de un especialista para dicha enfermedad.',
    
            AddDiseaseTitle: 'Añadir Enfermedad',
    
            DocumentAttachedSubtitle: 'SUBIDO CORRECTAMENTE'
        }
    }
}