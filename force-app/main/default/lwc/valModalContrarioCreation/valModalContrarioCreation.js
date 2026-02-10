import getContrarioRecordTypes from '@salesforce/apex/ValMainDocumentTypificationController.getContrarioRecordTypes';
import insertContrario from '@salesforce/apex/ValMainDocumentTypificationController.insertContrario';
import { api, LightningElement, track } from 'lwc';

export default class ValModalContrarioCreation extends LightningElement {

    @track showRecordTypeSelector = true;
    selectedRecordTypeId;

    @track recordTypeOptions = []

    @track fields = [
        {apiName: 'Name', value: '', required: true, type: 'text'},
        {apiName: 'Email__c', value: '', required: false, type: 'text'},
        {apiName: 'Phone__c', value: '', required: false, type: 'text'},
        {apiName: 'Address__c', value: '', required: false, type: 'text'},
        {apiName: 'Town__c', value: '', required: false, type: 'text'},
        {apiName: 'PostalCode__c', value: '', required: false, type: 'number'},
        {apiName: 'Province__c', value: '', required: false, type: 'text'},
    ]


    connectedCallback() {
        getContrarioRecordTypes()
        .then(result => {
            this.recordTypeOptions = result;
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }
    

    handleRecordTypeChange(event) {
        this.selectedRecordTypeId = event.detail.value;
    }

    handleNext() {
        if (this.selectedRecordTypeId) {
            this.showRecordTypeSelector = false;
        } else {
            alert('Por favor selecciona un tipo de registro.');
        }
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('closemodal'))
    }

    handleSave() {

        let requiredFieldPending = false
        const inputs = this.template.querySelectorAll('lightning-input-field');

        inputs.forEach(input  => {
            let field = this.fields.find(f => f.apiName === input.dataset.name);
            if (field) {
                field.value = input.value;
                if(field.required && !input.value) {
                    requiredFieldPending = true
                }
            }
        });

        if(!requiredFieldPending) {
            insertContrario({ recordWrapper: JSON.stringify(this.fields), recordTypeId: this.selectedRecordTypeId })
            .then(result => {
                this.dispatchEvent(new CustomEvent('closemodal', { detail: { Id: result } }))
            })
            .catch(error => {
                console.error('ERROR: ', error);
            })
        }
    }
}