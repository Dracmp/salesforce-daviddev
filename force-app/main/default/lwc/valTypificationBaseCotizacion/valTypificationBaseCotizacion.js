import { api, LightningElement, track, wire } from 'lwc';

//Apex
import createTypification from '@salesforce/apex/ValMainDocumentTypificationController.createTypification';
import getDocumentTypificationByContentDocument from '@salesforce/apex/ValMainDocumentTypificationController.getDocumentTypificationByContentDocument';
import sendInfoHeroku from '@salesforce/apex/ValMainDocumentTypificationController.sendInfoHeroku';
import callHerokuWS from '@salesforce/apex/ValMainDocumentTypificationController.callHerokuWS';

//Events
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import sendHerokuErrorEmail from '@salesforce/apex/ValMainDocumentTypificationController.sendHerokuErrorEmail';

export default class ValTypificationBaseCotizacion extends LightningElement {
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

      const myDate = this.template.querySelector('lightning-input-field[data-name="DocumentDate__c"]').value
      const selectedDate = new Date(myDate);
      const today = new Date();
      const twoMonthsAgo = new Date(today.setMonth(today.getMonth() - 2));

      if (selectedDate < twoMonthsAgo) {
          const errorToast = new ShowToastEvent({
              title: 'Error',
              message: 'No puedes seleccionar una fecha menor a 2 meses',
              variant: 'error',
              mode: 'dismissable'
          });
          this.dispatchEvent(errorToast);
      }
      else if (isValid) {
          this.showSpinner = true;
          this.doc = { ...this.doc, ['documentDate']: this.template.querySelector('lightning-input-field[data-name="DocumentDate__c"]').value }

          // Crear un objeto limpio solo con los campos necesarios
            const clientToSend = {
                clientId: this.client.clientId,
                FirstName: this.client.FirstName || '',
                LastName: this.client.LastName || '',
                Name: this.client.Name || '',
                PersonBirthdate: this.client.PersonBirthdate || '',
                DNI: this.client.DNI || '',
                PersonEmail: this.client.PersonEmail || '',  // Ya está
                Phone: this.client.Phone || '',  // Ya está
                OwnerName: this.client.OwnerName || '',
                OwnerId: this.client.OwnerId || ''
  };


          sendInfoHeroku({ client: JSON.stringify(clientToSend), doc: JSON.stringify(this.doc) })
              .then(result => {
                  if (result != null) {
                      callHerokuWS({ herokuWrapper: JSON.stringify(result), clientId: this.client.clientId, doc: JSON.stringify(this.doc) })
                          .then(result => {
                              this.callCreateTypification(clientToSend);
                          })
                          .catch(error => {
                              this.showSpinner = false;
                              this.dispatchEvent(
                                  new ShowToastEvent({
                                      title: 'Error al validar el documento de bases de cotización',
                                      message: error.body.message,
                                      variant: 'error'
                                  })
                              );
                              console.error('ERROR: ', error);
                              sendHerokuErrorEmail({ doc: JSON.stringify(this.doc), errorMessage: error.body.message })
                              .catch(error => {
                                  console.error('ERROR: ', error)
                              })
                          });
                  } else {
                      this.callCreateTypification(clientToSend);
                  }
              })
              .catch(error => {
                  this.showSpinner = false;
                  this.dispatchEvent(
                      new ShowToastEvent({
                          title: 'Error al validar el documento de bases de cotización',
                          message: error.body.message,
                          variant: 'error'
                      })
                  );
              });
      }
  }

  callCreateTypification(clientToSend) {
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