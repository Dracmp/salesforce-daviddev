import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import findRelatedAccounts from '@salesforce/apex/LeadRelatedAccountsController.findRelatedAccounts';
import { refreshApex } from '@salesforce/apex';

export default class LeadRelatedAccountsLWC extends NavigationMixin(LightningElement) {
    @api recordId;
    @track accounts = [];
    @track error;
    isLoading = true;
    _wired;

    @wire(findRelatedAccounts, { leadId: '$recordId' })
    wiredData(value) {
        this._wired = value;
        const { data, error } = value;
        if (data) {
            this.accounts = data.map(a => ({
                ...a,
                phoneTextClass: this._getPhoneTextClass(a.matchType),
                emailTextClass: this._getEmailTextClass(a.matchType),
                opportunities: (a.opportunities || []).map(o => ({
                    ...o,
                    createdDate: new Date(o.createdDate).toLocaleDateString('es-ES')
                }))
            }));
            this.error = undefined;
        } else if (error) {
            this.error = this._extractError(error);
            this.accounts = [];
        }
        this.isLoading = false;
    }

    get hasData() {
        return !this.isLoading && this.accounts.length > 0;
    }

    get showEmpty() {
        return !this.isLoading && this.accounts.length === 0 && !this.error;
    }

    async handleRefresh() {
        this.isLoading = true;
        this.error = undefined;
        try {
            await refreshApex(this._wired);
        } catch (e) {
            this.error = this._extractError(e);
        } finally {
            this.isLoading = false;
        }
    }

    handleNavigate(event) {
        event.preventDefault();
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                actionName: 'view'
            }
        });
    }

    _getMatchIcon(type) {
        switch (type) {
            case 'phone': return 'utility:call';
            case 'email': return 'utility:email';
            case 'both': return 'utility:link';
            default: return 'utility:question';
        }
    }

    _getMatchTooltip(type) {
        switch (type) {
            case 'phone': return 'Coincidencia por teléfono';
            case 'email': return 'Coincidencia por email';
            case 'both': return 'Coincidencia por teléfono y email';
            default: return 'Coincidencia desconocida';
        }
    }

        _getPhoneTextClass(matchType) {
            if (matchType === 'phone' || matchType === 'both') {
                return 'meta-text highlight';
            }
            return 'meta-text';
        }

        _getEmailTextClass(matchType) {
            if (matchType === 'email' || matchType === 'both') {
                return 'meta-text highlight';
            }
            return 'meta-text';
        }

    _extractError(err) {
        if (!err) return 'Error desconocido';
        if (Array.isArray(err.body)) {
            return err.body.map(e => e.message).join(', ');
        } else if (err.body && typeof err.body.message === 'string') {
            return err.body.message;
        } else if (typeof err.message === 'string') {
            return err.message;
        }
        return 'Error inesperado';
    }
}