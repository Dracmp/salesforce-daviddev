import { LightningElement, api } from 'lwc';
import generateUrl from '@salesforce/apex/StripeLinkService.generateUrl';

export default class StripeLink extends LightningElement {
    @api opportunityId;

    async connectedCallback() {
        let cs = await generateUrl({ opportunityId: this.opportunityId });
        if (cs && cs.url) {
            window.location.href = cs.url;
        }
    }
}