public with sharing class DocumentTypificationService {
    public interface DocumentTypificationServiceInterface {
        void handleFirstValorationDocument (List<DocumentTypification__c> documents);
    }

    public without sharing class DocumentTypificationServiceImpl implements DocumentTypificationServiceInterface {

        public void handleFirstValorationDocument (List<DocumentTypification__c> documents) {
           
            fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{Valoracion__c.SObjectType});

            Set<Id> valorationIds = new Set<Id>();
            for (DocumentTypification__c documentTypification : documents) {
                if (documentTypification.Valoracion__c != null) {
                    valorationIds.add(documentTypification.Valoracion__c);
                }
            }
            
            if (!valorationIds.isEmpty()) {
                List<Valoracion__c> valoracionesToUpdate = [
                    SELECT Id, First_Document_Added__c, First_Document_Date__c
                    FROM Valoracion__c 
                    WHERE Id IN :valorationIds
                    AND (First_Document_Added__c = false OR First_Document_Added__c = null)
                ];
                
                for (Valoracion__c val : valoracionesToUpdate) {
                    val.First_Document_Added__c = true;
                    val.First_Document_Date__c = System.today();
                    
                }
                
                uow.registerDirty(valoracionesToUpdate);
                uow.commitWork( );
            }
        }
    }
}