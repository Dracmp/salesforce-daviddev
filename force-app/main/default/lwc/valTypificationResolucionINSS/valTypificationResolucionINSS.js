import { api, LightningElement, track, wire } from 'lwc';

  //Apex
  import createTypification from '@salesforce/apex/ValMainDocumentTypificationController.createTypification';
  import getDocumentTypificationByContentDocument from '@salesforce/apex/ValMainDocumentTypificationController.getDocumentTypificationByContentDocument';
  import getRecordById from '@salesforce/apex/ValMainDocumentTypificationController.getRecordById';
  import returnEndDate from '@salesforce/apex/ValMainDocumentTypificationController.returnEndDate';

  export default class ValTypificationResolucionINSS extends LightningElement {
      @api doc;
      @api client;

      @track showSpinner = false;
      documentTypificationId;

      @wire(getDocumentTypificationByContentDocument, { contentDocumentId: '$doc.contentDocumentId' })
      wiredDocTypification({ error, data }) {
          if (data) {
              this.documentTypificationId = data.Id;
          } else if (error) {
              console.error('Error loading DocumentTypification:', error);
          }
      }

      connectedCallback() {
          if (!this.doc.valoracionId) {
              console.warn('No valoracionId found, skipping NotificationDate and EndDate fetch');
              return;
          }

          this.showSpinner = true;
          getRecordById({ recordIds: this.doc.valoracionId, objectName: 'Valoracion__c', objectFields: ['NotificationDate__c', 'EndDate__c'] })
          .then(result => {
              if (result && result.length > 0) {
                  this.doc = { ...this.doc, ['notificationDate']: result[0].NotificationDate__c || '' }
                  this.doc = { ...this.doc, ['endDate']: result[0].EndDate__c || '' }
              }
              this.showSpinner = false;
          })
          .catch(error => {
              console.error('ERROR:', error);
              this.showSpinner = false;
          })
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
              this.doc = { ...this.doc, ['notificationDate']: this.template.querySelector('lightning-input-field[data-name="NotificationDate__c"]').value }
              this.doc = { ...this.doc, ['organId']: this.template.querySelector('lightning-input-field[data-name="Organ__c"]').value }
              this.doc = { ...this.doc, ['resolutionType']: this.template.querySelector('lightning-input-field[data-name="INSSResolutionType__c"]').value }
              this.doc = { ...this.doc, ['endDate']: this.template.querySelector('lightning-input-field[data-name="EndDate__c"]').value }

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

      handleNotificationDateChange() {
          this.doc = { ...this.doc, ['notificationDate']: this.template.querySelector('lightning-input-field[data-name="NotificationDate__c"]').value }
          returnEndDate({ doc: JSON.stringify(this.doc), notificationDate: this.doc.notificationDate })
          .then(result => {
              this.doc = { ...this.doc, ['endDate']: result }
          })
          .catch(error => {
              console.error('ERROR:', error);
          })
      }
  }