import { api, LightningElement, track, wire } from 'lwc';

  //Apex
  import createTypification from '@salesforce/apex/ValMainDocumentTypificationController.createTypification';
  import getDocumentTypificationByContentDocument from '@salesforce/apex/ValMainDocumentTypificationController.getDocumentTypificationByContentDocument';

  export default class ValTypificationDni extends LightningElement {
      @api doc;
      @api client;

      @track showSpinner = false;
      documentTypificationData;

      @wire(getDocumentTypificationByContentDocument, { contentDocumentId: '$doc.contentDocumentId' })
      wiredDocTypification({ error, data }) {
          if (data) {
              console.log('DocumentTypification Data:', data);
              this.documentTypificationData = data;
          } else if (error) {
              console.error('Error loading DocumentTypification:', error);
          }
      }

      get validityDateDNIValue() {
          return this.documentTypificationData?.ValidityDateDNI__c || '';
      }

      get dniValue() {
          return this.documentTypificationData?.DNI__c || '';
      }

        @api
  createTypification() {
      //Se comprueba que todos los campos se rellenaron bien
      let allValid = [...this.template.querySelectorAll(".ob-input")];
      let isValid = allValid.reduce((validSoFar, inputFields) => {
          inputFields.reportValidity();
          return validSoFar && inputFields.reportValidity();
      }, true);

      if (isValid) {
          this.showSpinner = true;

          // Obtener el DNI del campo (extraído por IA)
          const dniExtracted = this.template.querySelector('lightning-input-field[data-name="DNI"]').value;

          // Actualizar doc con los campos de DocumentTypification
          this.doc = {
              ...this.doc,
              ['validityDateDNI']: this.template.querySelector('lightning-input-field[data-name="DniDate"]').value,
              ['dni']: dniExtracted
          };

          // Crear un objeto limpio solo con los campos necesarios para el Apex
          const clientToSend = {
              clientId: this.client.clientId,
              FirstName: this.template.querySelector('lightning-input-field[data-name="FirstName"]').value,
              LastName: this.template.querySelector('lightning-input-field[data-name="LastName"]').value,
              PersonBirthdate: this.template.querySelector('lightning-input-field[data-name="PersonBirthdate"]').value,
              DNI: dniExtracted || '',
              Name: this.client.Name || ''
          };

          console.log('CLIENT TO SEND:', clientToSend);
          console.log('CLIENT JSON:', JSON.stringify(clientToSend));
          console.log('DOC JSON:', JSON.stringify(this.doc));

          // IMPORTANTE: Usar clientToSend, NO this.client
          createTypification({ client: JSON.stringify(clientToSend), doc: JSON.stringify(this.doc) })
              .then(result => {
                  console.log('Result', result);
                  this.showSpinner = false;
                  this.dispatchEvent(new CustomEvent('closemodal', { detail: { Id: result } }));
              })
              .catch(error => {
                  console.error('Error:', error);
                  this.showSpinner = false;
              });
      }
  }


  }