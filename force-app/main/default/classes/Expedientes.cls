public class Expedientes {

    public class WonLostFlags implements TriggerAction.BeforeInsert, TriggerAction.BeforeUpdate {
        public void beforeInsert(List<CaseRecord__c> newList) {
            ExpedienteService.setWonLostFlags(newList);
        }

        public void beforeUpdate(List<CaseRecord__c> newList, List<CaseRecord__c> oldList) {
            ExpedienteService.setWonLostFlags(newList);
        }
    }

    public class UpdateParentAccountLastCaseRecordId implements TriggerAction.AfterUpdate, TriggerAction.AfterInsert {
        public void afterInsert(List<CaseRecord__c> newList) {
            ExpedienteService.setAccountLastCaseRecordId(newList);
        }

        public void afterUpdate(List<CaseRecord__c> newList, List<CaseRecord__c> oldList) {
            ExpedienteService.setAccountLastCaseRecordId(newList);
        }
    }

    public class CopyIdToExternalId implements TriggerAction.AfterInsert {
        public void afterInsert(List<CaseRecord__c> newList) {
            ExpedienteService.copyIdToExternalId(newList);
            TriggerBase.bypass('CaseRecord__c');
        }
    }
}