import { api, LightningElement } from 'lwc';

//Events
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ValValoracionDocumentTypification extends LightningElement {
    @api recordId;

    get acceptedFormats() {
        return ['.pdf', '.png', '.jpg', '.jpeg', '.doc', '.docx', '.xls', '.xlsx', '.mp3', '.mp4', '.zip', '.csv'];
    }

    handleUploadFinished(event) {
        // Get the list of uploaded files
        const uploadedFiles = event.detail.files;
        let uploadedFileNames = '';
        for (let i = 0; i < uploadedFiles.length; i++) {
            uploadedFileNames += uploadedFiles[i].name + ', ';
        }
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Correcto',
                message: uploadedFiles.length + ' Documento/s cargado correctamente: ' + uploadedFileNames,
                variant: 'success',
            }),
        );

        const child = this.template.querySelector('c-val-valoracion-pending');
        child.getDocuments();
    }
    
}