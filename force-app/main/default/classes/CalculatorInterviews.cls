public class CalculatorInterviews {

     public class FindDuplicates implements TriggerAction.BeforeUpdate {
        public void beforeUpdate(List<CalculatorInterview__c> newList, List<CalculatorInterview__c> oldList) {
            /* CalculatorInterviewService.setDuplicateAccount(new Map<Id, CalculatorInterview__c>(newList));
            CalculatorInterviewService.setDuplicateOpportunity(new Map<Id, CalculatorInterview__c>(newList)); */
        }
    }

    public class CreateParentRecords implements TriggerAction.AfterUpdate {
        public void afterUpdate(List<CalculatorInterview__c> newList, List<CalculatorInterview__c> oldList) {
            //CalculatorInterviewService.createParentRecords(new Map<Id, CalculatorInterview__c>(newList), new Map<Id, CalculatorInterview__c>(oldList));
        }
    } 

    public class RequestAssessment implements TriggerAction.AfterUpdate {
        public void afterUpdate(List<CalculatorInterview__c> newList, List<CalculatorInterview__c> oldList) {
            //CalculatorInterviewService.assessmentActions(new Map<Id, CalculatorInterview__c>(newList), new Map<Id, CalculatorInterview__c>(oldList));
        }
    }
}