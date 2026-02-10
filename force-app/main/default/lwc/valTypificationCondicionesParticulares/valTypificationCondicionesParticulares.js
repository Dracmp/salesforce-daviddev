import { api, LightningElement, track, wire } from 'lwc';

  //Apex
  import createTypification from '@salesforce/apex/ValMainDocumentTypificationController.createTypification';
  import getDocumentTypificationByContentDocument from '@salesforce/apex/ValMainDocumentTypificationController.getDocumentTypificationByContentDocument';

  export default class ValTypificationCondicionesParticulares extends LightningElement {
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

      get documentTypificationId() {
          return this.documentTypificationData?.Id || '';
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
              this.doc = { ...this.doc, ['documentDate']: this.template.querySelector('lightning-input-field[data-name="DocumentDate__c"]').value }
              this.doc = { ...this.doc, ['dateEffect']: this.template.querySelector('lightning-input-field[data-name="DateEffect__c"]').value }
              this.doc = { ...this.doc, ['policyNumber']: this.template.querySelector('lightning-input-field[data-name="PolicyNumber__c"]').value }
              this.doc = { ...this.doc, ['coveredContingencies']: this.template.querySelector('lightning-input-field[data-name="CoveredContingencies__c"]').value }
              this.doc = { ...this.doc, ['initialAmount']: this.template.querySelector('lightning-input-field[data-name="InitialAmount__c"]').value }
              this.doc = { ...this.doc, ['insuranceType']: this.template.querySelector('lightning-input-field[data-name="InsuranceType__c"]').value }
              this.doc = { ...this.doc, ['company']: this.template.querySelector('lightning-input-field[data-name="Company__c"]').value }

              // Crear un objeto limpio solo con los campos necesarios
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