import { api, LightningElement, track, wire } from 'lwc';

  //Apex
  import createTypification from '@salesforce/apex/ValMainDocumentTypificationController.createTypification';
  import getDocumentTypificationByContentDocument from '@salesforce/apex/ValMainDocumentTypificationController.getDocumentTypificationByContentDocument';
  import getINSSResolution from '@salesforce/apex/ValMainDocumentTypificationController.getINSSResolution';
  import getValoracionIdFromContentDocumentSimple from '@salesforce/apex/ValMainDocumentTypificationController.getValoracionIdFromContentDocumentSimple';

  export default class ValTypificationInformeSintesis extends LightningElement {
      @api doc;
      @api client;

      @track showSpinner = false;
      @track resolutions = [];
      documentTypificationId;
      documentTypificationData;
      valorationId;

      @wire(getValoracionIdFromContentDocumentSimple, {contentDocumentId: '$doc.contentDocumentId' })
      wiredValorationId({ error, data }) {
          if (data) {
            this.valorationId = data;
            getINSSResolution({ valorationId: this.valorationId })
            .then(result => {
                this.resolutions = result;
            })
            .catch(error => {
                console.error('ERROR: ', error)
            })
          } else if (error) {
              console.error('Error loading DocumentTypification:', error);
          }
      }

      @wire(getDocumentTypificationByContentDocument, { contentDocumentId: '$doc.contentDocumentId' })
      wiredDocTypification({ error, data }) {
          if (data) {
              this.documentTypificationId = data.Id;
              this.documentTypificationData = data;
          } else if (error) {
              console.error('Error loading DocumentTypification:', error);
          }
      }

      get resolutionValue() {
          return this.documentTypificationData?.INSSResolution__c || this.doc?.inssResolutionId || '';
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
              this.doc = { ...this.doc, ['diagnostic']: this.template.querySelector('lightning-input-field[data-name="Diagnostic__c"]').value }
              this.doc = { ...this.doc, ['documentDate']: this.template.querySelector('lightning-input-field[data-name="DocumentDate__c"]').value }
              this.doc = { ...this.doc, ['courtDate']: this.template.querySelector('lightning-input-field[data-name="CourtDate__c"]').value }
              this.doc = { ...this.doc, ['conclusion']: this.template.querySelector('lightning-input-field[data-name="Conclusion__c"]').value }
              this.doc = { ...this.doc, ['inssResolutionId']: this.template.querySelector('lightning-combobox[data-name="Resolution__c"]').value }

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