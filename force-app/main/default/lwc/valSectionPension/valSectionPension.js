import { LightningElement, api, track } from 'lwc';
import getPensionForValoracion from '@salesforce/apex/ValMainFlowController.getPensionForValoracion';
import getIntention from '@salesforce/apex/ValMainFlowController.getIntention';

export default class ValSectionPension extends LightningElement {
    @api valoracionId;
    @track pension;
    @track intention;
    @track isLoading = true;

    connectedCallback() {
        console.log('🔄 [ValSectionPension] cargando datos para valoracionId:', this.valoracionId);
        Promise.all([
            getPensionForValoracion({ valoracionId: this.valoracionId }),
            getIntention({ valoracionId: this.valoracionId })
        ])
        .then(([pensionResult, intentionResult]) => {
            this.pension = pensionResult;
            this.intention = intentionResult;
            this.isLoading = false;
            console.log('✅ [ValSectionPension] Pension:', this.pension);
            console.log('✅ [ValSectionPension] Intention:', this.intention);
        })
        .catch(error => {
            console.error('❌ [ValSectionPension] Error:', error);
            this.isLoading = false;
        });
    }

    get pensionAmount() {
        if (!this.pension || !this.intention) return null;
        if (this.intention === 'IPA') return this.pension.Pension_IPA__c;
        if (this.intention === 'GI') return this.pension.Pension_GI__c;
        if (this.intention === 'IPT') return this.pension.Pension_IPT__c;
        return null;
    }

    get gananciaAmount() {
        if (!this.pension || !this.intention) return null;
        if (this.intention === 'IPA') return this.pension.Ganancia_IPA__c;
        if (this.intention === 'GI') return this.pension.Ganancia_GI__c;
        if (this.intention === 'IPT') return this.pension.Ganancia_IPT__c;
        return null;
    }

    get hasPension() {
        return this.pension != null;
    }
}