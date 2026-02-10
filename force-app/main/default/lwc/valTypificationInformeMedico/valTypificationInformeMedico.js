import { api, LightningElement, track, wire } from 'lwc';

  //Apex
  import createTypification from '@salesforce/apex/ValMainDocumentTypificationController.createTypification';
  import getDocumentTypificationByContentDocument from '@salesforce/apex/ValMainDocumentTypificationController.getDocumentTypificationByContentDocument';

  export default class ValTypificationInformeMedico extends LightningElement {
      @api doc;
      @api client;

      @track showSpinner = false;
      documentTypificationId;
      documentTypificationData;

      @wire(getDocumentTypificationByContentDocument, { contentDocumentId: '$doc.contentDocumentId' })
      wiredDocTypification({ error, data }) {
          if (data) {
              this.documentTypificationId = data.Id;
              this.documentTypificationData = data;
          } else if (error) {
              console.error('Error loading DocumentTypification:', error);
          }
      }

      get diseaseDetailValue() {
          return this.documentTypificationData?.DiseaseDetail__c || this.doc?.diseaseDetailId || '';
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
              this.doc = { ...this.doc, ['diseaseDetailId']: this.template.querySelector('lightning-combobox[data-name="valoracionId"]').value }
              this.doc = { ...this.doc, ['documentDate']: this.template.querySelector('lightning-input-field[data-name="DocumentDate__c"]').value }
              this.doc = { ...this.doc, ['reportType']: this.template.querySelector('lightning-input-field[data-name="ReportType__c"]').value }
              this.doc = { ...this.doc, ['speciality']: this.template.querySelector('lightning-input-field[data-name="Specialty__c"]').value }
              this.doc = { ...this.doc, ['description']: this.template.querySelector('lightning-input-field[data-name="Description__c"]').value }
              this.doc = { ...this.doc, ['plan']: this.template.querySelector('lightning-input-field[data-name="Plan__c"]').value }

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

      get enfermedadesOptions() {
          return this.client.diseaseList.map(disease => {
              return { label: disease.Disease__r.Name, value: disease.Id };
          });
      }
  }