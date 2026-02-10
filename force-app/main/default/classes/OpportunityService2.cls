public without sharing class OpportunityService2 {
    public interface OpportunityService2Interface {
        Map<String, Object> createOpportunityFromForm(Opportunity opp);
        Map<String, Object> updateFieldsOpportunity(Opportunity updatedOpportunity);
    }

    public without sharing class OpportunityService2Impl implements OpportunityService2Interface {
        
        public Map<String, Object> createOpportunityFromForm(Opportunity opp) {
            Map<String, Object> result = new Map<String, Object>();
            
            Savepoint sp = Database.setSavePoint();
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ Opportunity.sObjectType});

            try {
                uow.registerNew(opp);
                uow.commitWork();
                result.put('success', true);
                result.put('oppId', opp.Id); // Devuelve el ID de la oportunidad creada
            } catch(Exception e) {
                result.put('success', false);
                result.put('error', e.getMessage());
            }
            return result;
        }  
        
        public Map<String, Object> updateFieldsOpportunity(Opportunity updatedOpportunity){
            Map<String, Object> result = new Map<String, Object>();

            fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ Opportunity.SObjectType});

            try {
                uow.registerDirty(updatedOpportunity);
                uow.commitWork();
                result.put('success', true);
                result.put('oppId', updatedOpportunity.Id); // Devuelve el ID de la oportunidad creada
            } catch(Exception e) {
                result.put('success', false);
                result.put('error', e.getMessage());
            }
            return result;   
        } 
    }
}