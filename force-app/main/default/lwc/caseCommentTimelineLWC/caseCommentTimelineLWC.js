import { LightningElement, api, track } from 'lwc';
import getComments from '@salesforce/apex/CaseCommentTimelineController.getComments';

export default class CaseCommentTimelineLWC extends LightningElement {
    @api recordId;
    @track comments = [];
    @track hasMore = false;

    // UI state
    selectedFilter = 'all';
    selectedSort = 'DESC';
    includeUnpublished = false;
    searchTerm = '';
    pageSize = 5;
    offset = 0;

    // Dropdown options
    filterOptions = [
        { label: 'Todos los comentarios', value: 'all' },
        { label: 'Hechos por ti', value: 'us' },
        { label: 'Hechos por el cliente', value: 'customer' },
        { label: 'Este mes', value: 'thisMonth' },
        { label: 'El mes pasado', value: 'lastMonth' },
        { label: 'Últimos 3 meses', value: 'last3Months' },
        { label: 'Último año', value: 'lastYear' }
    ];
    sortOptions = [
        { label: 'Más recientes', value: 'DESC' },
        { label: 'Más antiguos', value: 'ASC' }
    ];
    pageSizeOptions = [
        { label: 'Mostrar 5', value: 5 },
        { label: 'Mostrar 10', value: 10 },
        { label: 'Ver todos', value: 999 }
    ];

    connectedCallback() {
        this.loadComments();
    }

    loadComments({ append = false } = {}) {
    const offset = this.comments.length;
    getComments({
        caseId: this.recordId,
        filterBy: this.selectedFilter,
        sortOrder: this.selectedSort,
        limitSize: this.pageSize + 1,
        searchTerm: this.searchTerm,
        offset: offset
    })
    .then(result => {
        const search = this.searchTerm?.trim().toLowerCase();

        const mapped = result.map(c => {
            const body = c.CommentBody || '';
            const highlighted = search && search.length >= 3
                ? body.replace(new RegExp(`(${search})`, 'gi'), '<mark>$1</mark>')
                : body;

            return {
                ...c,
                createdDateFormatted: new Date(c.createdDate).toLocaleString(),
                highlightedBody: highlighted
            };
        });

        this.hasMore = mapped.length > this.pageSize;
        const visible = mapped.slice(0, this.pageSize);
        this.comments = append ? [...this.comments, ...visible] : visible;
    })
    .catch(error => console.error('Error loading comments:', error));
}

renderedCallback() {
    this.comments.forEach(comment => {
        const el = this.template.querySelector(`[data-id="${comment.id}"]`);
        if (el) {
            el.innerHTML = comment.highlightedBody;
        }
    });
}

    handleFilterChange(event) {
        this.selectedFilter = event.detail.value;
        this.resetAndLoad();
    }
    handleSortChange(event) {
        this.selectedSort = event.detail.value;
        this.resetAndLoad();
    }
        handleSearch(event) {
        this.searchTerm = event.detail.value;
        if (this.searchTerm.length >= 3 || this.searchTerm === '') {
            this.resetAndLoad();
        }
    }
    handlePageSizeChange(event) {
        this.pageSize = parseInt(event.detail.value, 10);
        this.resetAndLoad();
    }

    loadMore() {
    this.offset = this.comments.length;
    this.loadComments({ append: true });
}

    resetAndLoad() {
        this.offset = 0;
        this.comments = [];
        this.loadComments();
    }
}