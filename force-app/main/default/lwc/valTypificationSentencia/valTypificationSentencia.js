import { api, LightningElement, track, wire } from 'lwc';

  //Apex
  import createTypification from '@salesforce/apex/ValMainDocumentTypificationController.createTypification';
  import getDocumentTypificationByContentDocument from '@salesforce/apex/ValMainDocumentTypificationController.getDocumentTypificationByContentDocument';
  import getSentences from '@salesforce/apex/ValMainDocumentTypificationController.getSentences';
  import getSentenceById from '@salesforce/apex/ValMainDocumentTypificationController.getSentenceById';

  export default class ValTypificationSentencia extends LightningElement {
      @api doc;
      @api client;

      @track showSpinner = false;
      @track sentences = [];

      documentTypificationId;
      documentTypificationData;
      sentenceData;

      @wire(getDocumentTypificationByContentDocument, { contentDocumentId: '$doc.contentDocumentId' })
      wiredDocTypification({ error, data }) {
          if (data) {
              this.documentTypificationId = data.Id;
              this.documentTypificationData = data;

              console.log('DocumentTypification loaded:', data);
              console.log('Valoracion__c:', data.Valoracion__c); // CON ACENTO

              // Cargar sentencias filtradas por valoración
              if (data.Valoracion__c) { // CON ACENTO
                  this.loadSentences(data.Valoracion__c); // CON ACENTO
              } else {
                  // Si no hay valoración, cargar todas
                  this.loadSentences(null);
              }

              // Si ya tiene una sentencia asociada, cargar sus datos
              if (data.Sentence__c) {
                  this.loadSentenceData(data.Sentence__c);
              }
          } else if (error) {
              console.error('Error loading DocumentTypification:', error);
          }
      }

      loadSentences(valorationId) {
          console.log('Loading sentences for valoration:', valorationId);

          getSentences({ valorationId: valorationId })
              .then(result => {
                  console.log('Sentences loaded:', result);
                  this.sentences = result;
              })
              .catch(error => {
                  console.error('Error loading sentences:', error);
              });
      }

      loadSentenceData(sentenceId) {
          getSentenceById({ sentenceId: sentenceId })
              .then(result => {
                  if (result) {
                      this.sentenceData = result;
                  }
              })
              .catch(error => {
                  console.error('Error loading Sentence:', error);
              });
      }

      get sentenceValue() {
          return this.documentTypificationData?.Sentence__c || this.doc?.sentenceId || '';
      }

      get sentenceNumberValue() {
          return this.sentenceData?.SentenceNumber__c || this.doc?.sentenceNumber || '';
      }

      get courtNameValue() {
          return this.sentenceData?.Court__r?.Name || this.doc?.courtName || '';
      }

      get sentenceDecisionValue() {
          return this.sentenceData?.SentenceDecision__c || this.doc?.sentenceDecision || '';
      }

      get ratioDecidendiValue() {
          return this.sentenceData?.RatioDecidendi__c || this.doc?.ratioDecidendi || '';
      }

      get provenFactValue() {
          return this.sentenceData?.ProvenFact__c || this.doc?.provenFact || '';
      }

      handleSentenceChange(event) {
          const selectedSentenceId = event.detail.value;
          if (selectedSentenceId) {
              this.loadSentenceData(selectedSentenceId);
          }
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

              const selectedSentenceId = this.template.querySelector('lightning-combobox[data-name="Sentence__c"]').value;

              // Si hay una sentencia seleccionada, solo enviar el ID
              if (selectedSentenceId) {
                  this.doc = {
                      ...this.doc,
                      ['sentenceId']: selectedSentenceId,
                      ['documentDate']: this.template.querySelector('lightning-input-field[data-name="DocumentDate__c"]').value
                  };
              } else {
                  // Si no hay sentencia seleccionada, enviar los campos para crear una nueva
                  this.doc = {
                      ...this.doc,
                      ['documentDate']: this.template.querySelector('lightning-input-field[data-name="DocumentDate__c"]').value,
                      ['sentenceNumber']: this.template.querySelector('lightning-input[data-name="SentenceNumber__c"]').value,
                      ['courtName']: this.template.querySelector('lightning-input[data-name="Court__c"]').value,
                      ['sentenceDecision']: this.template.querySelector('lightning-textarea[data-name="SentenceDecision__c"]').value,
                      ['ratioDecidendi']: this.template.querySelector('lightning-textarea[data-name="RatioDecidendi__c"]').value,
                      ['provenFact']: this.template.querySelector('lightning-textarea[data-name="ProvenFact__c"]').value
                  };
              }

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