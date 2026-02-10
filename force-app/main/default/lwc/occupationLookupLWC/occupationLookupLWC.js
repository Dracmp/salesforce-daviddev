import { LightningElement, api, track, wire } from 'lwc';
import searchOccupations from '@salesforce/apex/OccupationLookupController.searchOccupations';

export default class OccupationLookupLWC extends LightningElement {
    @api label = 'Select Occupation';
    @api placeholder = 'Search Occupation...';

    @track searchTerm = ''; // This allows the user to type freely
    @track occupations = [];
    @track showDropdown = false;

    @api selectedOccupationId = '';
    @api selectedOccupationName = '';
    @api selectedOccupationCNO = '';

    handleSearch(event) {
        this.searchTerm = event.target.value; // Keep user input in the field
        if (this.searchTerm.length > 2) {
            searchOccupations({ searchTerm: this.searchTerm })
                .then(result => {
                    this.occupations = result;
                    this.showDropdown = true;
                })
                .catch(error => {
                    console.error('Error fetching occupations:', error);
                });
        } else {
            this.showDropdown = false;
        }
    }

    handleSelect(event) {
        this.selectedOccupationId = event.currentTarget.dataset.id;
        this.selectedOccupationName = event.currentTarget.dataset.name;
        this.selectedOccupationCNO = event.currentTarget.dataset.cno;

        // Instead of forcing the input to be locked, keep user input flexible
        this.searchTerm = this.selectedOccupationName; // Show selection but allow changes
        this.showDropdown = false;

        // Send selected values to Flow
        this.dispatchEvent(new CustomEvent('valuechange', { 
            detail: { 
                id: this.selectedOccupationId, 
                name: this.selectedOccupationName, 
                cno: this.selectedOccupationCNO 
            }
        }));
    }

    handleClear() {
        this.searchTerm = '';  // Allow user to clear input
        this.selectedOccupationId = '';
        this.selectedOccupationName = '';
        this.selectedOccupationCNO = '';
        this.showDropdown = false;
    }

    get hasResults() {
        return this.occupations.length > 0;
    }
}