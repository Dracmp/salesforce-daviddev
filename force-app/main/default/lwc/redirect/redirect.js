import {LightningElement, api} from 'lwc';

export default class Redirect extends LightningElement {

    @api recordId;
    @api templateName;

    renderedCallback() {
        location.href = window.location.origin + '/apex/ContractPDFPreviewer?id=' + this.recordId + '&templateName=' + this.templateName;
    }
}