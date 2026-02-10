import discardTypification from '@salesforce/apex/ValMainDocumentTypificationController.discardTypification';
  import { api, LightningElement, track } from 'lwc';

  export default class ValModalDiscard extends LightningElement {
      @api doc;
      @api client;

      @track disabledTypification = false;
      @track disabledValoracion = false;
      @track isSaving = false; // AÑADIR ESTA LÍNEA

      @track isPdf = false;
      @track isImage = false;

      imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'svg', 'webp'];

      connectedCallback() {
          this.initData();
      }

      initData() {
          this.disabledTypification = this.doc.type && this.doc.type.trim() !== '';
          this.disabledValoracion = this.doc.valoracionId && this.doc.valoracionId.trim() !== '';
          this.isPdf = this.doc.extension.toLowerCase() === 'pdf';
          this.isImage = this.imageExtensions.includes(this.doc.extension.toLowerCase());
          this.setTypificationComponent();
      }

      setTypificationComponent() {
          // if (this.doc.type === 'DNI') this.isDNI = true;
          // if (this.doc.type === 'Informe médico') this.isInformeMedico = true;
          // if (this.doc.type === 'Certificado IAE') this.isCertificadoIAE = true;
      }

      // Función para verificar si una extensión es de imagen
      isImageExtension(fileName) {
          const extension = fileName.split('.').pop().toLowerCase();
          return this.imageExtensions.includes(extension);
      }

      @api
      handleSave() {
          // AÑADIR ESTA VALIDACIÓN
          if (this.isSaving) {
              return; // Prevenir múltiples clicks
          }

          //Se comprueba que todos los campos se rellenaron bien
          let allValid = [...this.template.querySelectorAll(".ob-input")];
          let isValid = allValid.reduce((validSoFar, inputFields) => {
              inputFields.reportValidity();
              return validSoFar && inputFields.reportValidity();
          }, true);

          if(isValid) {
              this.isSaving = true; // AÑADIR ESTA LÍNEA

              this.doc = { ...this.doc, ['rejectedReason']: this.template.querySelector('lightning-input-field[data-name="RejectedReason"]').value }
              this.doc = { ...this.doc, ['rejectedReasonDescription']: this.template.querySelector('lightning-input-field[data-name="RejectedReasonDescription"]').value }

              // Crear objeto cliente con todos los campos requeridos
              const clientToSend = {
                  clientId: this.client.clientId,
                  FirstName: this.client.FirstName || '',
                  LastName: this.client.LastName || '',
                  Name: this.client.Name || '',
                  PersonBirthdate: this.client.PersonBirthdate || '',
                  DNI: this.client.DNI || '',
                  PersonEmail: this.client.PersonEmail || '',
                  Phone: this.client.Phone || '',
                  OwnerName: this.client.OwnerName || '',
                  OwnerId: this.client.OwnerId || ''
              };

              discardTypification({ client: JSON.stringify(clientToSend), doc: JSON.stringify(this.doc) })
              .then(result => {
                  this.isSaving = false; // AÑADIR ESTA LÍNEA
                  this.dispatchEvent(new CustomEvent('closemodal', { detail: { Id: result } }));
              })
              .catch(error => {
                  this.isSaving = false; // AÑADIR ESTA LÍNEA
                  console.error('Error:', error);
              });
          }
      }

      handleCloseModal(event){
          this.dispatchEvent(new CustomEvent('closemodal', { detail: {Id: event.detail.Id}}));
      }

      handleOnChange(event){
          this.doc = { ...this.doc, [event.target.name]: event.target.value };
      }

      get valoracionesOptions() {
          return this.client.valorationList.map(client => {
              return { label: client.Name, value: client.Id };
          });
      }

      get showTypification(){
          return (this.doc.type !== null && this.doc.valoracionId !== null) && (this.doc.type !== '' && this.doc.valoracionId !== '');
      }
  }