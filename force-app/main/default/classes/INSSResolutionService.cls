public with sharing class INSSResolutionService {

    public interface INSSResolutionServiceInterface {
        Map<String, Object> createINSSResolutionFromForm(INSSResolution__c inssResolution);
    }

    public without sharing class INSSResolutionServiceImpl implements INSSResolutionServiceInterface {
        
        public Map<String, Object> createINSSResolutionFromForm(INSSResolution__c inssResolution) {
            Map<String, Object> result = new Map<String, Object>();
            
            Savepoint sp = Database.setSavePoint();
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ INSSResolution__c.sObjectType});

            try {
                uow.registerNew(inssResolution);
                uow.commitWork();
                result.put('success', true);
                result.put('inssResolutionId', inssResolution.Id);
            } catch(Exception e) {
                result.put('success', false);
                result.put('error', e.getMessage());
            }
            return result;
        }
    }
}