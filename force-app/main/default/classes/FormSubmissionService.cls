public without sharing class FormSubmissionService {

    public interface FormSubmissionServiceInterface {
        void updateFormSubmission(FormSubmission__c fs);
        Map<String, Object> createFormSubmission(FormSubmission__c formSubmission);
    }

    public without sharing class FormSubmissionServiceImpl implements FormSubmissionServiceInterface {

        public void updateFormSubmission(FormSubmission__c fs) {
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                    new List<Schema.SObjectType>{ FormSubmission__c.SObjectType }
                );

            uow.registerDirty(fs);
            uow.commitWork();
        }        
        
        public Map<String, Object> createFormSubmission(FormSubmission__c formSubmission) {
            Map<String, Object> result = new Map<String, Object>();
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                    new List<Schema.SObjectType>{ FormSubmission__c.SObjectType }
                );

            try {
                uow.registerNew(formSubmission);
                uow.commitWork();
                result.put('success', true);
                result.put('Id', formSubmission.Id);
            } catch (Exception e) {
                System.debug('Error en createFormSubmission: ' + e.getMessage());
                result.put('success', false);
                result.put('error', e.getMessage());                  
            }

            return result;  
        }    
    }    
}