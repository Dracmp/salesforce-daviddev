import { LightningElement, wire } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import getAssessments from '@salesforce/apex/MyAssessmentController.getAssessments';

export default class MyAssessment extends NavigationMixin(LightningElement) {
  get showComponent() {
    if (this.pageRef?.state?.app === 'commeditor') {
      return true;
    }

    if (this.assessments.data && this.assessments.data.length) {
      return true;
    }

    return false;
  }

  @wire(CurrentPageReference)
  pageRef;

  @wire(getAssessments)
  assessments;

  handleClick() {
    this[NavigationMixin.Navigate]({
      type: 'standard__recordPage',
      attributes: {
        recordId: this.assessments.data[0].Id,
        actionName: 'view'
      }
    });
  }
}