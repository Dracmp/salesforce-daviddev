public without sharing class LaborSituationDetailService {
 
    public interface ILaborSituationDetailService{
        Map<String, Object> createLaborSituationBajaMedica (LaborSituationDetail__c laborSituation);
        Map<String, Object> createLaborSituationTrabajando (LaborSituationDetail__c laborSituation);
        Map<String, Object> createLaborSituationParo (LaborSituationDetail__c laborSituation);
        Map<String, Object> createLaborSituationFromOppForm (LaborSituationDetail__c laborSituation);
        Map<String, Object> updateLaborSituation( List<LaborSituationDetail__c> laborSituation);
    }

    public without sharing class LaborSituationDetailServiceImpl implements ILaborSituationDetailService {
    
        public  Map<String, Object> createLaborSituationBajaMedica (LaborSituationDetail__c laborSituation) {

            Map<String, Object> resultMap = new Map<String, Object>();

            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ LaborSituationDetail__c.sObjectType});

            Savepoint sp = Database.setSavePoint();

            try {
                uow.registerNew(laborSituation);
                uow.commitWork();
                resultMap.put('success', true);
        
            } catch(DmlException e) {
                resultMap.put('success', false);
                resultMap.put('error', 'An error occurred while registering labor information: ' + e.getMessage());
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        
            return resultMap;

        }

        public  Map<String, Object> createLaborSituationTrabajando (LaborSituationDetail__c laborSituation) {

            Map<String, Object> resultMap = new Map<String, Object>();

            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ LaborSituationDetail__c.sObjectType});

            Savepoint sp = Database.setSavePoint();

            try {
                uow.registerNew(laborSituation);
                uow.commitWork();
                resultMap.put('success', true);
        
            } catch(DmlException e) {
                resultMap.put('success', false);
                resultMap.put('error', 'An error occurred while registering labor information: ' + e.getMessage());
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        
            return resultMap;

        }

        public  Map<String, Object> createLaborSituationParo (LaborSituationDetail__c laborSituation) {

            Map<String, Object> resultMap = new Map<String, Object>();

            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ LaborSituationDetail__c.sObjectType});

            Savepoint sp = Database.setSavePoint();

            try {
                uow.registerNew(laborSituation);
                uow.commitWork();
                resultMap.put('success', true);
        
            } catch(DmlException e) {
                resultMap.put('success', false);
                resultMap.put('error', 'An error occurred while registering labor information: ' + e.getMessage());
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        
            return resultMap;
        }

        public Map<String, Object> updateLaborSituation(List<LaborSituationDetail__c> laborSituation) {

            Map<String, Object> resultMap = new Map<String, Object>();

            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ LaborSituationDetail__c.sObjectType }
            );
            try {
                uow.registerDirty(laborSituation);
                uow.commitWork();
                resultMap.put('success', true);
            } catch (DmlException e) {
                resultMap.put('success', false);
                resultMap.put('error', 'An error occurred while registering labor information: ' + e.getMessage());
                System.debug('The following exception has occurred: ' + e.getMessage());
            }

            return resultMap;            
        }

        public Map<String, Object> createLaborSituationFromOppForm(LaborSituationDetail__c laborSituation) {
            Map<String, Object> resultMap = new Map<String, Object>();

            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ LaborSituationDetail__c.sObjectType});

            Savepoint sp = Database.setSavePoint();

            try {
                uow.registerNew(laborSituation);
                uow.commitWork();
                resultMap.put('success', true);
                resultMap.put('laborSituationId', laborSituation.Id);
        
            } catch(DmlException e) {
                resultMap.put('success', false);
                resultMap.put('error', 'An error occurred while registering labor information: ' + e.getMessage());
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        
            return resultMap;
        }
    }
}