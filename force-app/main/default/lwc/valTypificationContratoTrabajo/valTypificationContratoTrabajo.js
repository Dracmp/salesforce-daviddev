import { api, LightningElement, track, wire } from 'lwc';

//Apex
import createTypification from '@salesforce/apex/ValMainDocumentTypificationController.createTypification';
import getDocumentTypificationByContentDocument from '@salesforce/apex/ValMainDocumentTypificationController.getDocumentTypificationByContentDocument';
import getBuyerPersona from '@salesforce/apex/ValMainDocumentTypificationController.getBuyerPersona';

export default class ValTypificationContratoTrabajo extends LightningElement {

    @api doc;
    @api client;
    @track newContrario;

    @track showSpinner = false;

    @track newCompanyModal = false;

    @track buyerPersona;
    valoracionId;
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

    connectedCallback() {
        this.valoracionId = this.client?.documentList?.[0]?.valoracionId;
        if (this.valoracionId) {
            getBuyerPersona({ valoracionId: this.valoracionId })
                .then(result => {
                    console.log('BuyerPersona__c:', result);
                    this.buyerPersona = result;
                })
                .catch(error => {
                    console.error('Error al obtener BuyerPersona__c:', error);
                });
        }
    }

    @api
    createTypification() {
        // Se validan todos los campos
        let allValid = [...this.template.querySelectorAll(".ob-input")];
        let isValid = allValid.reduce((validSoFar, inputField) => {
            inputField.reportValidity();
            return validSoFar && inputField.reportValidity();
        }, true);

        if (isValid) {
            this.showSpinner = true;
            // Solo si no se trata de Marta, se incluye la situación laboral
            if (!this.isMarta) {
                this.doc = {
                    ...this.doc,
                    laboralSituationId: this.template.querySelector('lightning-combobox[data-name="laboralSituationId"]').value
                };
            }
            
            this.doc = { ...this.doc, ['profession']: this.template.querySelector('lightning-input-field[data-name="Profession__c"]').value }
            this.doc = { ...this.doc, ['entryDate']: this.template.querySelector('lightning-input-field[data-name="EntryDate__c"]').value }
            this.doc = { ...this.doc, ['professionalCategory']: this.template.querySelector('lightning-input-field[data-name="ProfessionalCategory__c"]').value }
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

            console.log('CLIENT TO SEND:', clientToSend);
            console.log('CLIENT JSON:', JSON.stringify(clientToSend));
            console.log('DOC JSON:', JSON.stringify(this.doc));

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

    handleNewCompany() {
        this.newCompanyModal = true
    }

    handleCloseModal(event) {
        this.newCompanyModal = false;
        if (event.detail) {
            this.newContrario = event.detail.Id
        }
    }


    get situacionesOptions() {
        return this.client.laboralSituationList.map(situation => {
            return { label: situation.Name, value: situation.Id };
        });
    }

    get isMarta() {
        return this.buyerPersona === 'persona_5';
    }

}