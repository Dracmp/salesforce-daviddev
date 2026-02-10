/* eslint-disable vars-on-top */
import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import submitApprovalProcess from '@salesforce/apex/UploadContractController.submitApprovalProcess';
import deletePreviousContract from '@salesforce/apex/UploadContractController.deletePreviousContract';

export default class UploadContract extends NavigationMixin(LightningElement) {
  @api recordId;

  get acceptedFormats() {
    return ['.pdf'];
  }

  async handleUploadFinished() {
    await deletePreviousContract({ recordId: this.recordId });
    var result = await submitApprovalProcess({ recordId: this.recordId });

    if (result) {
      this[NavigationMixin.Navigate]({
        type: 'standard__recordPage',
        attributes: {
          recordId: this.recordId,
          actionName: 'view'
        }
      });
    } else {
        console.error('submitApprovalProcess: ' + result);
    }

    this.dispatchEvent(new CloseActionScreenEvent());
  }
}