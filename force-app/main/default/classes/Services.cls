public class Services {

    public class FormatIban implements TriggerAction.BeforeInsert, TriggerAction.BeforeUpdate {
        public void beforeInsert(List<Services__c> newList) {
            List<Services__c> services = new List<Services__c>();

            for (Services__c s : newList) {
                s.Iban__c = IbanUtilities.format(s.Iban__c);
            }
        }

        public void beforeUpdate(List<Services__c> newList, List<Services__c> oldList) {
            List<Services__c> services = new List<Services__c>();

            for (Services__c s : newList) {
                s.Iban__c = IbanUtilities.format(s.Iban__c);
            }
        }
    }

    public class Naming implements TriggerAction.BeforeInsert {
        public void beforeInsert(List<Services__c> newList) {
            ServiceService.setName(newList);
        }
    }

    public class Pricing implements TriggerAction.BeforeInsert {
        public void beforeInsert(List<Services__c> newList) {
            ServiceService.setFee(newList);
        }
    }

    public class TemplateTexts implements TriggerAction.BeforeInsert {
        public void beforeInsert(List<Services__c> newList) {
            ServiceService.setTemplateText(newList);
            ServiceService.setPaymentPlanText(newList);
        }
    }

    public class GenerateCaseRecords implements TriggerAction.AfterInsert, TriggerAction.AfterUpdate {
        public void afterInsert(List<Services__c> newList) {
            Set<Id> serviceIds = new Set<Id>();

            for (Services__c s : newList) {
                if (
                    s.ValidatedIdStage__c == 'Retrieved'
                ) {
                    serviceIds.add(s.Id);
                }
            }

            ServiceService.createRecords(serviceIds);
        }

        public void afterUpdate(List<Services__c> newList, List<Services__c> oldList) {
            Map<Id, Services__c> oldMap = new Map<Id, Services__c>(oldList);
            Set<Id> serviceIds = new Set<Id>();

            for (Services__c s : newList) {
                if (
                    s.ValidatedIdStage__c != oldMap.get(s.Id).ValidatedIdStage__c &&
                    s.ValidatedIdStage__c == 'Retrieved'
                ) {
                    serviceIds.add(s.Id);
                }
            }

            ServiceService.createRecords(serviceIds);
        }
    }
}