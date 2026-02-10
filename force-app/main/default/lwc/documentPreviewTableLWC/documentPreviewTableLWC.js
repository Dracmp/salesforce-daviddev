import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import fetchDocuments from '@salesforce/apex/documentPreviewTableController.fetchDocuments';

export default class DocumentPreviewTable extends NavigationMixin(LightningElement) {
    @api recordId;
    @api objectApiName; // Capture the object API name

    documents = [];
    escritoDocuments = [];
    medicalDocuments = [];
    otherDocuments = [];
    paginatedEscritoDocuments = [];
    paginatedMedicalDocuments = [];
    paginatedOtherDocuments = [];
    currentPageEscrito = 1;
    currentPageMedical = 1;
    currentPageOther = 1;
    pageSize = 10;
    error;
    sortFieldEscrito = '';
    sortDirectionEscrito = 'asc';
    sortFieldMedical = '';
    sortDirectionMedical = 'asc';
    sortFieldOther = '';
    sortDirectionOther = 'asc';

    // Fetch documents based on recordId and objectApiName
    @wire(fetchDocuments, { recordId: '$recordId', objectApiName: '$objectApiName' })
    wiredDocuments({ error, data }) {
        if (data) {
            this.processDocuments(data);
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.documents = [];
            this.medicalDocuments = [];
            this.otherDocuments = [];
        }
    }

    processDocuments(data) {
        this.documents = data.map(doc => {
            const documentType =
                doc.type === 'Informe médico'
                    ? `${doc.type || ''} - ${doc.specialty || ''} - ${doc.reportType || ''}`.replace(/ - $/, '')
                    : doc.type || '';

            return {
                ...doc,
                statusClass: this.getStatusClass(doc.status),
                rawDocumentDate: doc.documentDate, // valor original para ordenar
                rawCreatedDate: doc.createdDate,   // valor original para ordenar
                documentDate: doc.documentDate ? this.formatDate(doc.documentDate) : '-', // visible en UI
                createdDate: doc.createdDate ? this.formatDate(doc.createdDate) : '-',   // visible en UI
                recordUrl: `/lightning/r/DocumentTypification__c/${doc.id}/view`,
                description: doc.description || '',
                documentType,
                rejectedReason: doc.rejectedReason || '',
                displayStatus: doc.status === 'Rechazado' && doc.rejectedReason
                    ? `${doc.rejectedReason}`
                    : doc.status,
                documentName: doc.name || '-'
            };
        });

        //  Sort documents by status
        this.documents.sort((a, b) => this.getStatusOrder(a.status) - this.getStatusOrder(b.status));

        //  Apply the sorting to escritos, medical and other documents
        this.escritoDocuments = this.documents.filter(doc => doc.type === 'Escrito');
        this.medicalDocuments = this.documents.filter(doc => doc.type === 'Informe médico');
        this.otherDocuments = this.documents.filter(doc => doc.type !== 'Informe médico' && doc.type !== 'Escrito');

        this.sortDocuments(this.escritoDocuments, 'rawDocumentDate', 'desc');
        this.sortDocuments(this.medicalDocuments, 'rawDocumentDate', 'desc');
        this.sortDocuments(this.otherDocuments, 'rawDocumentDate', 'desc');

        this.updatePaginatedEscrito();
        this.updatePaginatedMedical();
        this.updatePaginatedOther();
    }

    // Pagination methods for Escrito Documents
    updatePaginatedEscrito() {
        const start = (this.currentPageEscrito - 1) * this.pageSize;
        const end = this.currentPageEscrito * this.pageSize;
        this.paginatedEscritoDocuments = this.escritoDocuments.slice(start, end);
    }

    previousPageEscrito() {
        if (this.currentPageEscrito > 1) {
            this.currentPageEscrito--;
            this.updatePaginatedEscrito();
        }
    }

    nextPageEscrito() {
        if (this.currentPageEscrito < Math.ceil(this.escritoDocuments.length / this.pageSize)) {
            this.currentPageEscrito++;
            this.updatePaginatedEscrito();
        }
    }

    // Pagination methods for Medical Documents
    updatePaginatedMedical() {
        const start = (this.currentPageMedical - 1) * this.pageSize;
        const end = this.currentPageMedical * this.pageSize;
        this.paginatedMedicalDocuments = this.medicalDocuments.slice(start, end);
    }

    previousPageMedical() {
        if (this.currentPageMedical > 1) {
            this.currentPageMedical--;
            this.updatePaginatedMedical();
        }
    }

    nextPageMedical() {
        if (this.currentPageMedical < Math.ceil(this.medicalDocuments.length / this.pageSize)) {
            this.currentPageMedical++;
            this.updatePaginatedMedical();
        }
    }

    // Pagination methods for Other Documents
    updatePaginatedOther() {
        const start = (this.currentPageOther - 1) * this.pageSize;
        const end = this.currentPageOther * this.pageSize;
        this.paginatedOtherDocuments = this.otherDocuments.slice(start, end);
    }

    previousPageOther() {
        if (this.currentPageOther > 1) {
            this.currentPageOther--;
            this.updatePaginatedOther();
        }
    }

    nextPageOther() {
        if (this.currentPageOther < Math.ceil(this.otherDocuments.length / this.pageSize)) {
            this.currentPageOther++;
            this.updatePaginatedOther();
        }
    }

    handleSort(event) {
        event.preventDefault();

        let field = event.target.dataset.field;

        // Ajuste para ordenar usando el campo "raw"
        if (field === 'documentDate') field = 'rawDocumentDate';
        if (field === 'createdDate') field = 'rawCreatedDate';

        const isEscrito = event.target.closest('.escrito-table') !== null;
        const isMedical = event.target.closest('.medical-table') !== null;

        if (isEscrito) {
            this.sortDirectionEscrito =
                this.sortFieldEscrito === field && this.sortDirectionEscrito === 'asc'
                    ? 'desc'
                    : 'asc';
            this.sortFieldEscrito = field;

            this.sortDocuments(this.escritoDocuments, field, this.sortDirectionEscrito);
            this.updatePaginatedEscrito();
        } else if (isMedical) {
            this.sortDirectionMedical =
                this.sortFieldMedical === field && this.sortDirectionMedical === 'asc'
                    ? 'desc'
                    : 'asc';
            this.sortFieldMedical = field;

            this.sortDocuments(this.medicalDocuments, field, this.sortDirectionMedical);
            this.updatePaginatedMedical();
        } else {
            this.sortDirectionOther =
                this.sortFieldOther === field && this.sortDirectionOther === 'asc'
                    ? 'desc'
                    : 'asc';
            this.sortFieldOther = field;

            this.sortDocuments(this.otherDocuments, field, this.sortDirectionOther);
            this.updatePaginatedOther();
        }
    }

    sortDocuments(array, field, direction) {
        array.sort((a, b) => {
            let valA = a[field] || '';
            let valB = b[field] || '';

            return direction === 'asc' ? (valA > valB ? 1 : -1) : (valA < valB ? 1 : -1);
        });
    }   

    
    // Method to open the Salesforce file preview modal
    previewFile(event) {
        const contentDocumentId = event.target.dataset.id;

        if (contentDocumentId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__namedPage',
                attributes: {
                    pageName: 'filePreview'
                },
                state: {
                    recordIds: contentDocumentId,
                    selectedRecordId: contentDocumentId
                }
            });
        }
    }


    // Format a date as DD/MM/YYYY
    formatDate(dateString) {
        const date = new Date(dateString);
        const day = String(date.getDate()).padStart(2, '0');
        const month = String(date.getMonth() + 1).padStart(2, '0'); // Months are zero-based
        const year = date.getFullYear();
        return `${day}/${month}/${year}`;
    }


    //////////////// GETTERS /////////////

    // Escrito sort symbols
    get sortSymbolDocumentNameEscrito() {
        return this.sortFieldEscrito === 'documentName' ? (this.sortDirectionEscrito === 'asc' ? '↑' : '↓') : '';
    }
    get sortSymbolDocumentDateEscrito() {
        return this.sortFieldEscrito === 'rawDocumentDate' ? (this.sortDirectionEscrito === 'asc' ? '↑' : '↓') : '';
    }

    // Medical sort symbols
    get sortSymbolDocumentTypeMedical() {
    return this.sortFieldMedical === 'documentType' ? (this.sortDirectionMedical === 'asc' ? '↑' : '↓') : '';
    }
    get sortSymbolDocumentDateMedical() {
        return this.sortFieldMedical === 'rawDocumentDate' ? (this.sortDirectionMedical === 'asc' ? '↑' : '↓') : '';
    }
    get sortSymbolCreatedDateMedical() {
        return this.sortFieldMedical === 'rawCreatedDate' ? (this.sortDirectionMedical === 'asc' ? '↑' : '↓') : '';
    }
    get sortSymbolStatusMedical() {
        return this.sortFieldMedical === 'status' ? (this.sortDirectionMedical === 'asc' ? '↑' : '↓') : '';
    }

    // Other sort symbols
    get sortSymbolDocumentTypeOther() {
        return this.sortFieldOther === 'documentType' ? (this.sortDirectionOther === 'asc' ? '↑' : '↓') : '';
    }
    get sortSymbolDocumentDateOther() {
        return this.sortFieldOther === 'rawDocumentDate' ? (this.sortDirectionOther === 'asc' ? '↑' : '↓') : '';
    }
    get sortSymbolCreatedDateOther() {
        return this.sortFieldOther === 'rawCreatedDate' ? (this.sortDirectionOther === 'asc' ? '↑' : '↓') : '';
    }
    get sortSymbolStatusOther() {
        return this.sortFieldOther === 'status' ? (this.sortDirectionOther === 'asc' ? '↑' : '↓') : '';
    }
    
    // Determine the CSS class based on the status value

    getStatusClass(status) {
        if (!status) {
            return 'unknown-status';
        }
        switch (status.toLowerCase()) {
            case 'validado':
                return 'validated';
            case 'rechazado':
                return 'rejected';
            case 'pendiente de validar':
                return 'pending';
            default:
                return 'unknown-status';
        }
    }

    // Escrito pagination getters
    get isFirstPageEscrito() {
        return this.currentPageEscrito === 1;
    }

    get isLastPageEscrito() {
        return this.currentPageEscrito === Math.ceil(this.escritoDocuments.length / this.pageSize);
    }

    get showPaginationEscrito() {
        return this.escritoDocuments.length > this.pageSize;
    }

    // Medical pagination getters
    get isFirstPageMedical() {
        return this.currentPageMedical === 1;
    }

    get isLastPageMedical() {
        return this.currentPageMedical === Math.ceil(this.medicalDocuments.length / this.pageSize);
    }

    get showPaginationMedical() {
        return this.medicalDocuments.length > this.pageSize;
    }

    // Other pagination getters
    get isFirstPageOther() {
        return this.currentPageOther === 1;
    }

    get isLastPageOther() {
        return this.currentPageOther === Math.ceil(this.otherDocuments.length / this.pageSize);
    }

    get showPaginationOther() {
        return this.otherDocuments.length > this.pageSize;
    }

    //  Helper function to define sorting order
    getStatusOrder(status) {
        const order = {
            'Pendiente de validar': 1, // First
            'Validado': 2,  // Second
            'Rechazado': 3  // Last
        };
        return order[status] || 4; // Default value if status is unknown
    }

    //  Boolean to check if there are documents or not
    get showNoDocumentsMessage() {
        return this.documents.length === 0;
    }

    get showEscritoDocuments() {
        return this.escritoDocuments.length > 0;
    }

    get showMedicalDocuments() {
        return this.medicalDocuments.length > 0;
    }

    get showOtherDocuments() {
        return this.otherDocuments.length > 0;
    }

}