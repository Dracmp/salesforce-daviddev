public class Opportunities {
    public class SetAsClosedWon implements TriggerAction.BeforeInsert, TriggerAction.BeforeUpdate {
        public void beforeInsert(List<Opportunity> newList) {
            List<Opportunity> opportunities = new List<Opportunity>();

            for (Opportunity o : newList) {
                if (o.SignedOrRetrievedVID__c || o.Budget_Confirmed__c) {
                    opportunities.add(o);
                }
            }

            OpportunityService.setAsClosedWon(opportunities);
        }

        public void beforeUpdate(List<Opportunity> newList, List<Opportunity> oldList) {
            Map<Id, Opportunity> oldMap = new Map<Id, Opportunity>(oldList);
            List<Opportunity> opportunities = new List<Opportunity>();

            for (Opportunity o : newList) {
                if (
                    (
                        o.SignedOrRetrievedVID__c != oldMap.get(o.Id).SignedOrRetrievedVID__c &&
                        o.SignedOrRetrievedVID__c
                    ) ||
                    (
                        o.Budget_Confirmed__c != oldMap.get(o.Id).Budget_Confirmed__c &&
                        o.Budget_Confirmed__c
                    )
                ) {
                    opportunities.add(o);
                }
            }

            OpportunityService.setAsClosedWon(opportunities);
        }
    }

    public class GenerateCaseRecords implements TriggerAction.AfterInsert, TriggerAction.AfterUpdate {
        public void afterInsert(List<Opportunity> newList) {
            Set<Id> opportunityIds = new Set<Id>();

            for (Opportunity o : newList) {
                if (o.SignedOrRetrievedVID__c || o.Budget_Confirmed__c) {
                    opportunityIds.add(o.Id);
                }
            }

            OpportunityService.sendContractEmail(opportunityIds);
        }

        public void afterUpdate(List<Opportunity> newList, List<Opportunity> oldList) {
            Map<Id, Opportunity> oldMap = new Map<Id, Opportunity>(oldList);
            Set<Id> opportunityIds = new Set<Id>();

            for (Opportunity o : newList) {
                if (
                    (
                        o.SignedOrRetrievedVID__c != oldMap.get(o.Id).SignedOrRetrievedVID__c &&
                        o.SignedOrRetrievedVID__c
                    ) ||
                    (
                        o.Budget_Confirmed__c != oldMap.get(o.Id).Budget_Confirmed__c &&
                        o.Budget_Confirmed__c
                    )
                ) {
                    opportunityIds.add(o.Id);
                }
            }

            OpportunityService.sendContractEmail(opportunityIds);
        }
    }

    public class OpportunityProducts implements TriggerAction.AfterInsert {
        public void afterInsert(List<Opportunity> newList) {
            OpportunityService.generateLineItems(newList);
        }
    }

    public class CallScript implements TriggerAction.BeforeUpdate {
        public void beforeUpdate(List<Opportunity> newList, List<Opportunity> oldList) {
            OpportunityService.setCallScript(newList);
        }
    }

    public class SetPricebook implements TriggerAction.BeforeInsert {
        public void beforeInsert(List<Opportunity> newList) {
            OpportunityService.setPricebook(newList);
        }
    }

    public class SetName implements TriggerAction.BeforeInsert {
        public void beforeInsert(List<Opportunity> newList) {
            OpportunityService.setName(newList);
        }
    }

    public class SetCloseDate implements TriggerAction.BeforeInsert, TriggerAction.BeforeUpdate {
        public void beforeInsert(List<Opportunity> newList) {
            OpportunityService.setCloseDate(newList, new Map<Id, Opportunity>());
        }

        public void beforeUpdate(List<Opportunity> newList, List<Opportunity> oldList) {
            OpportunityService.setCloseDate(newList, new Map<Id, Opportunity>(oldList));
        }
    }

    public class PreventDeleteOnCadence implements TriggerAction.BeforeDelete {
        public void beforeDelete(List<Opportunity> oldList) {
            OpportunityService.preventDeleteOnCadence(oldList);
        }
    }

    public class UnenrollFromCadence implements TriggerAction.AfterUpdate {
        public void afterUpdate(List<Opportunity> newList, List<Opportunity> oldList) {
            OpportunityService.unenrollOpportunities(newList, new Map<Id, Opportunity>(oldList));
        }
    }
}