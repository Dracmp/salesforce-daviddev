import getDocumentTypification from '@salesforce/apex/ValAttachmentCardController.getDocumentTypification';
import sendDocumentAttachment from '@salesforce/apex/ValAttachmentCardController.sendDocumentAttachment';
import sendMultipleDocumentAttachment from '@salesforce/apex/ValAttachmentCardController.sendMultipleDocumentAttachment';
import sendDiseaseDocumentAttachment from '@salesforce/apex/ValAttachmentCardController.sendDiseaseDocumentAttachment';
import getAllDiseaseDocuments from '@salesforce/apex/ValAttachmentCardController.getAllDiseaseDocuments';

import { api, LightningElement, track } from 'lwc';

export default class ValAttachmentCard extends LightningElement {
    @api valid;
    @api document;
    @api documenttype;
    @api otherregimes;
    @api otherregimesvalue = false;
    @api multiple = false;

    @track uploaded = false;
    @track filesData = [];
    @track showModal = false;
    @track medicalDocuments = [];

    fileDocumentName;
    fileContent;
    fileUploaded = false;
    fileAttached = false;
    sendingFileAvailable = false;
    showSpinner = false;

    fileValidatedFlag = false;
    fileRejectedFlag = false;
    fileInValidationFlag = false;

    connectedCallback() {
        console.log('🟢 document recibido en valAttachmentCard:', JSON.stringify(this.document));
        this.getDocuments();
    }

    renderedCallback() {
        console.log('✅ document.title en renderedCallback:', this.document?.title);
        console.log('⛳ multiple flag:', this.multiple);
    }

    handleChange(event) {
        const files = event.target.files;
        if (!files || files.length === 0) return;
    
        if (this.multiple || this.isMedicalReport) {
            for (let i = 0; i < files.length; i++) {
                const file = files[i];
                const reader = new FileReader();
                reader.onloadend = () => {
                    const fileContent = reader.result.split(',')[1];
    
                    const fileRecord = {
                        fileName: file.name,
                        fileContent: fileContent
                    };
    
                    // ✅ Añadir metadata para informes médicos
                    if (this.isMedicalReport && this.document?.diseaseDetailId) {
                        fileRecord.diseaseDetailId = this.document.diseaseDetailId;
                        fileRecord.category = 'medico';
                        fileRecord.buyerPersona = this.document.buyerPersona;
                    }
    
                    this.filesData = [...this.filesData, fileRecord];
                    this.fileUploaded = true;
                    this.sendingFileAvailable = true;
                };
                reader.readAsDataURL(file);
            }
        } else {
            const file = files[0];
            const reader = new FileReader();
            reader.onloadend = () => {
                this.fileDocumentName = file.name;
                this.fileContent = reader.result.split(',')[1];
                this.fileUploaded = true;
                this.fileAttached = false;
                this.sendingFileAvailable = true;
                this.fileValidatedFlag = false;
                this.fileRejectedFlag = false;
                this.fileInValidationFlag = false;
            };
            reader.readAsDataURL(file);
        }
    }    
    handleInput() {
        const selector = this.multiple || this.isMedicalReport ? '[data-id="fileInputMultiple"]' : '[data-id="fileInputSingle"]';
        const input = this.template.querySelector(selector);
        if (input) input.click();
    }

    handleSendingClick() {
        if (this.multiple || this.isMedicalReport) {
            this.sendMultipleAttachments();
        } else {
            this.sendAttachment();
        }
    }

    sendAttachment() {
        if (!this.fileContent) return;
        this.showSpinner = true;

        if (this.isMedicalReport) {
            const diseaseDetailId = this.document?.documentTypificationId;
            sendDiseaseDocumentAttachment({
                fileName: this.fileDocumentName,
                fileContent: this.fileContent,
                strWrapper: JSON.stringify(this.document),
                valoracionId: this.valid,
                docType: 'Informe médico',
                diseaseDetailId
            })
                .then(() => {
                    this.resetFileState();
                    this.getDocuments();
                })
                .catch(error => console.error('❌ ERROR en sendDiseaseDocumentAttachment:', error))
                .finally(() => { this.showSpinner = false; });
        } else {
            sendDocumentAttachment({
                fileName: this.fileDocumentName,
                fileContent: this.fileContent,
                strWrapper: JSON.stringify(this.document),
                valoracionId: this.valid,
                docType: this.documenttype
            })
                .then(result => {
                    this.fileValidatedFlag = !!result.fileValidated;
                    this.fileRejectedFlag = !!result.fileRejected;
                    this.fileInValidationFlag = !!result.fileInValidation;
                    this.fileDocumentName = result.fileAttachmentName;
                    this.resetFileState();
                    this.getDocuments();
                    setTimeout(() => {
                        this.dispatchEvent(new CustomEvent('refreshdocuments', { bubbles: true, composed: true }));
                    }, 3000);
                })
                .catch(error => console.error('❌ ERROR en sendDocumentAttachment:', error))
                .finally(() => { this.showSpinner = false; });
        }
    }

    async sendMultipleAttachments() {
        if (!this.filesData.length) return;
        this.showSpinner = true;

        const promises = this.filesData.map(file => {
            return sendDiseaseDocumentAttachment({
                fileName: file.fileName,
                fileContent: file.fileContent,
                strWrapper: JSON.stringify(this.document),
                valoracionId: this.valid,
                docType: 'Informe médico',
                diseaseDetailId: file.diseaseDetailId
            });
        });

        try {
            await Promise.all(promises);
            this.filesData = [];
            this.getDocuments();

            // ✅ Trigger parent refresh
            setTimeout(() => {
                this.dispatchEvent(new CustomEvent('refreshdocuments', {
                    bubbles: true,
                    composed: true
                }));
            }, 300); // Slight delay to let Apex commit
        } catch (error) {
            console.error('❌ ERROR en bucle sendDiseaseDocumentAttachment:', error);
        } finally {
            this.showSpinner = false;
        }
    }

    removeFile(event) {
        const index = event.target.dataset.index;
        if (index !== undefined) {
            this.filesData.splice(index, 1);
            this.filesData = [...this.filesData];
            this.fileUploaded = this.filesData.length > 0;
        }
    }

    getDocuments() {
        if (this.isMedicalReport) {
            const valoracionId = this.valid;
            getAllDiseaseDocuments({ valoracionId })
                .then(result => {
                    this.medicalDocuments = result;
                    console.log('📦 Recuperados en getAllDiseaseDocuments:', JSON.stringify(result));
                    this.resetFileState();
                })
                .catch(error => console.error('❌ Error en getAllDiseaseDocuments:', error))
                .finally(() => { this.showSpinner = false; });
        } else {
            getDocumentTypification({ recordId: this.valid, docType: this.documenttype })
                .then(result => {
                    if (result && result.length) {
                        this.document = { ...result[0] };
                        this.fileDocumentName = this.document.fileAttachmentName;
                        this.fileValidatedFlag = !!this.document.fileValidated;
                        this.fileRejectedFlag = !!this.document.fileRejected;
                        this.fileInValidationFlag = !!this.document.fileInValidation;
                        this.fileUploaded = !!this.document.fileAttachmentName;
                        this.fileAttached = !!this.document.fileAttachmentName;
                    }
                })
                .catch(error => console.error('❌ ERROR en getDocumentTypification:', error))
                .finally(() => { this.showSpinner = false; });
        }
    }

    resetFileState() {
        this.fileUploaded = false;
        this.fileContent = null;
        this.sendingFileAvailable = false;
        this.fileAttached = false;
    }
    
    get inputId() {
        return this.multiple || this.isMedicalReport ? 'fileInputMultiple' : 'fileInputSingle';
    }


    get isMedicalReport() {
        return this.document?.subtitle === 'INFORME MÉDICO';
    }

/* get filteredMedicalDocuments() {
    if (!this.medicalDocuments || !this.medicalDocuments.length || !this.document?.diseaseDetailId) return [];

    console.log('🧪 Filtering documents for diseaseDetailId:', this.document?.diseaseDetailId);
    console.log('📦 Total medicalDocuments:', this.medicalDocuments?.length);
    console.log('📦 All medicalDocuments:', JSON.stringify(this.medicalDocuments));

    return this.medicalDocuments.filter(
        doc => doc.diseaseDetailId === this.document.diseaseDetailId
    );
} */    

get filteredMedicalDocuments() {
    console.log('🧪 Filtering documents for diseaseDetailId:', this.document?.diseaseDetailId);
    console.log('📦 Total medicalDocuments:', this.medicalDocuments?.length);
    console.log('📦 All medicalDocuments:', JSON.stringify(this.medicalDocuments));

    // si no hay disease detail no devuelves nada
    if (!this.document?.diseaseDetailId) return [];

    let filtered = [];

    // si hay medicalDocuments hace esto
    if (this.medicalDocuments && this.medicalDocuments.length) {
        filtered = this.medicalDocuments.filter(
            doc => doc.diseaseDetailId === this.document.diseaseDetailId
        );
    }

    // si no encuentra medicalDocuments por asincronía se añade como fallback
    const currentDocId = this.document?.documentTypificationId;
    const alreadyIncluded = filtered.some(
        doc => doc.documentTypificationId === currentDocId
    );

    if (!alreadyIncluded && this.document?.fileAttachmentName) {
        console.log('📄 Adding fallback document to filteredMedicalDocuments:', this.document);
        filtered.push({
            ...this.document,
            uniqueKey: `${currentDocId || 'fallback'}-local`
        });
    }

    return filtered;
}

    get fileinvalidation() {
        return this.fileInValidationFlag;
    }

    get filerejected() {
        return this.fileRejectedFlag;
    }

    get filevalidated() {
        return this.fileValidatedFlag;
    }

    get mostrarSubidaPendiente() {
        return this.fileUploaded && !this.fileValidatedFlag && !this.fileInValidationFlag && !this.fileRejectedFlag;
    }

    get mostrarFormulario() {
        return !this.fileUploaded && !this.fileValidatedFlag && !this.fileInValidationFlag && !this.fileRejectedFlag && !this.fileDocumentName;
    }

    get showspinner() {
        return this.showSpinner;
    }

    openModal() {
        this.showModal = true;
    }

    closeModal() {
        this.showModal = false;
    }

    get filePreviewUrl() {
        if (!this.document?.contentDocumentId) return null;
        return `/sfc/servlet.shepherd/document/download/${this.document.contentDocumentId}`;
    }

    get medicalDocsWithKey() {
    // Adds a unique `uniqueKey` to each doc so LWC doesn’t complain about key collisions
    return (this.filteredMedicalDocuments || []).map((doc, index) => {
        return {
            ...doc,
            uniqueKey: `${doc.documentTypificationId || 'doc'}-${index}`
        };
    });
}

}