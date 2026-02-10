import { LightningElement, wire, track } from 'lwc';
import getCaseComments from '@salesforce/apex/PremiumCustomCommentsController.getCaseComments';

export default class ApexDatatableExample extends LightningElement {
    @track data;
    @track columns = [
        { label: 'Usuario', fieldName: 'CreatedBy.Name', type: 'text'},
        { label: 'Fecha de creación', fieldName: 'CreatedDate', type: 'date'},
        { label: 'Comentario', fieldName: 'CommentBody', type: 'text'},
    ];

    @wire(getCaseComments) caseRecords({ error, data }) {
        if (data) {
            this.data = data;
        } else if (error) {
            this.data = undefined;
        }     
    };
}