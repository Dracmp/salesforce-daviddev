import getDiseaseInformation from '@salesforce/apex/ValDocumentDiseaseController.getDiseaseInformation';
import getDocumentAttachments from '@salesforce/apex/ValDocumentDiseaseController.getDocumentAttachments';
import sendDiseaseAttachment from '@salesforce/apex/ValDocumentDiseaseController.sendDiseaseAttachment';
import { api, LightningElement, track } from 'lwc';

export default class ValDocumentDisease extends LightningElement {

    @api diseasename;
    @api diseaseid;
    @track filesData = []
    fileDocumentName;
    attachment
    attachmentVisible = false

    showSpinner = true;
    answerButtonAvailable = false;
    attachButtonAvailable = false;

    sendingFileAvailable = false

    disease;

    LABELS = {
        Subtitle: 'ENFERMEDAD O PATOLOGÍA',
        AnswerButton: 'responder'
    }

    CONSTANTS = {
        MEDICAL_REPORT_DOCUMENT_TYPIFICATION: 'Informe médico'
    }

    connectedCallback() {

        getDiseaseInformation({recordId: this.diseaseid})
            .then(result => {
                this.disease = result;

                if(this.disease.QuestionsAnswered__c) {
                    this.answerButtonAvailable = false;
                    this.attachButtonAvailable = true;
                    this.getDocumentAttachments();
        
                } else {
                    this.answerButtonAvailable = true;
                    this.attachButtonAvailable = false;
                    this.showSpinner = false;
                }
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })

    }

    renderedCallback() {
        if(this.attachment) {
            console.log('ATTACHMENTS: ', this.attachment)
            if(this.attachment.fileRejected) {
                this.template.querySelector('.articleCard').style.border = "2px solid #c9563d";
            } else {
                this.template.querySelector('.articleCard').style.border = "none";
            }
        }
    }


    /*
    *
    *    HANDLE CLICK EVENTS
    *
    */
    handleAnswerClick(event) {
        const customEvent = new CustomEvent('returnquestions', {
            detail: { disease: this.disease }
        });
        this.dispatchEvent(customEvent);
    }

    // Input buttons clicked events
    handleChange(event) {

        for(const fileNum in event.target.files){

            const file = event.target.files[fileNum];
            if(file) {
                const reader = new FileReader();
                reader.onloadend = () => {
                    const fileContent = reader.result.split(',')[1]
                    this.filesData.push({'fileName': file.name, 'fileContent': fileContent})
                    this.sendingFileAvailable = true;
                }
                reader.readAsDataURL(file)
            }
        }
    }

    // File uploaded events
    handleInput(event) {
        this.template.querySelector('.documentInput').click();
    }

    // Sending button clicked events
    handleSendingClick(event) {
        this.showSpinner = true
        console.log(this.filesData)
        if(this.filesData) {
            this.sendingFileAvailable = false;

            sendDiseaseAttachment({ fileAttachment: JSON.stringify(this.filesData), diseaseId: this.diseaseid, 
                diseaseName: this.diseasename, docType: this.CONSTANTS.MEDICAL_REPORT_DOCUMENT_TYPIFICATION })
            .then(result => {
                this.getDocumentAttachments()
                this.filesData = []
            })
            .catch(error => {
                console.error('ERROR -sendDocumentAttachment-: ', error)
            })
        } 
    }

    /*
    *
    *   PRIVATE METHODS
    *
    */
    getDocumentAttachments() {
        getDocumentAttachments({recordId: this.diseaseid})
        .then(result => {
            this.attachment = result.files;

            this.showSpinner = false;
            this.dispatchEvent(new CustomEvent('returndocument', 
                {detail: {
                    id: this.diseaseid,
                    docList: this.attachment
                }}))
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }
}