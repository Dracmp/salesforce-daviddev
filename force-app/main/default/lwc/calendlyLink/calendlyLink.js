import { LightningElement, api } from 'lwc';
import calendlyUrl from '@salesforce/apex/OpportunityWizardService.getCalendlyUrl';

export default class CalendlyLink extends LightningElement {
    @api opportunityId;

    async connectedCallback() {
        let url = await calendlyUrl({ opportunityId: this.opportunityId });
        if (url) {
            window.location.href = url;
        }
    }
}