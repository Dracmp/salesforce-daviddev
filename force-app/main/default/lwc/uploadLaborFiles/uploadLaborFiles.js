import { LightningElement, track, api } from 'lwc';
import renameDocuments from '@salesforce/apex/HerokuIntegrationController.renameDocuments';
import getDocumentUrls from '@salesforce/apex/HerokuIntegrationController.getDocumentUrls';
import sendDataToHeroku from '@salesforce/apex/HerokuIntegrationController.sendDataToHeroku';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class UploadLaborFiles extends LightningElement {
    @api recordId; // ID de la cuenta
    @track showLaborFileUpload = true;
    @track showCotizationFileUpload = true;
    @track showCausativeDateInput = false;
    @track showSendButton = false;
    @track showLoadingMessage = false;
    @track showSuccessMessage = false;
    @track cardTitle = 'Cálculo de Pensión de Incapacidad Permanente'; 



    laborFileId;
    cotizationFileId;
    causativeDate;

    acceptedFormats = ['.pdf'];

    handleLaborFileUpload(event) {
        const uploadedFiles = event.detail.files;
        if (uploadedFiles && uploadedFiles.length > 0) {
            this.laborFileId = uploadedFiles[0].documentId; // Obtener el ContentDocumentId
            this.renameUploadedFile(this.laborFileId, 'vida_laboral'); // Renombrar el archivo en Apex a vida_laboral
            this.showLaborFileUpload = false;
            this.updateCardTitle(); 

            if (this.cotizationFileId) {
                this.showCausativeDateInput = true;
            }
        }
    }

    handleCotizationFileUpload(event) {
        const uploadedFiles = event.detail.files;
        if (uploadedFiles && uploadedFiles.length > 0) {
            this.cotizationFileId = uploadedFiles[0].documentId; // Obtener el ContentDocumentId
            this.renameUploadedFile(this.cotizationFileId, 'bases_cotizacion'); // Renombrar el archivo en Apex a bases_cotizacion
            this.showCotizationFileUpload = false;

            if (this.laborFileId) {
                this.showCausativeDateInput = true;
            }
        }
    }

    renameUploadedFile(documentId, newFileName) {
        renameDocuments({ contentDocumentId: documentId, newFileName: newFileName })
            .then(() => {
                this.showToast('Success', 'El archivo ha sido renombrado a ' + newFileName, 'success');
            })
            .catch(error => {
                this.showToast('Error', 'No se pudo renombrar el archivo: ' + error.body.message, 'error');
                console.error('Error al renombrar el archivo:', error);
            });
    }

    handleCausativeDateChange(event) {
        this.causativeDate = event.target.value;
        this.showSendButton = true;
        this.updateCardTitle(); 
    }

    sendToHeroku() {
        if (this.laborFileId && this.cotizationFileId && this.causativeDate && this.recordId) {
            // Ocultar el botón de enviar y mostrar el mensaje de carga
            this.showSendButton = false;
            this.showCausativeDateInput = false;
            this.showLoadingMessage = true;
            this.updateCardTitle(); 


            // Intentos máximos
            const maxAttempts = 5;
            let attempts = 0;

            const fetchDocumentUrls = () => {
                getDocumentUrls({ accountId: this.recordId })
                    .then(result => {
                        const vidaLaboralUrl = result['vidaLaboral'];
                        const basesCotizacionUrl = result['basesCotizacion'];

                        if (vidaLaboralUrl && basesCotizacionUrl) {
                            // Si se encuentran las URLs, enviamos los datos a Heroku
                            sendDataToHeroku({
                                causativeDate: this.causativeDate,
                                accountId: this.recordId,
                                vidaLaboralUrl: vidaLaboralUrl,
                                basesCotizacionUrl: basesCotizacionUrl
                            })
                            .then(response => {
                                this.showLoadingMessage = false;
                                this.showSuccessMessage = true;
                                this.updateCardTitle(); 

                            })
                            .catch(error => {
                                this.showLoadingMessage = false;
                                this.showToast('Error', 'Error al enviar datos a Heroku.', 'error');
                            });
                        } else {
                            // Si no se encuentran las URLs, reintentamos
                            attempts++;
                            if (attempts < maxAttempts) {
                                setTimeout(fetchDocumentUrls, 2000); // Intentamos de nuevo después de 2 segundos
                            } else {
                                this.showLoadingMessage = false;
                                this.showToast('Error', 'No se pudieron obtener las URLs de los documentos después de varios intentos.', 'error');
                            }
                        }
                    })
                    .catch(error => {
                        this.showLoadingMessage = false;
                        this.showToast('Error', 'Error al obtener las URLs de los documentos: ' + error.body.message, 'error');
                    });
            };

            // Iniciar el primer intento
            fetchDocumentUrls();

        } else {
            this.showToast('Warning', 'Por favor, complete todos los campos antes de enviar.', 'warning');
        }
    }
    
    updateCardTitle() {
        if (this.showSuccessMessage) {
            this.cardTitle = 'Cálculo realizado con éxito';
        } else if (this.showLoadingMessage) {
            this.cardTitle = 'Realizando el cálculo...';
        } else if (this.showCausativeDateInput) {
            this.cardTitle = 'Preparado para enviar los datos';
        } else if (!this.showLaborFileUpload || !this.showCotizationFileUpload) {
            this.cardTitle = 'Subida de archivos completada';
        }
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }
}