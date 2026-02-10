import { LightningElement, api } from 'lwc';
import wizard from 'c/opportunityWizard';

export default class OpportunityWizardQuickAction extends LightningElement {
  @api recordId;

  @api invoke() {
    wizard.open({
      size: 'large',
      description: "New Opportunity",
      label: 'New Opportunity',
      recordId: this.recordId
    });
  }
}