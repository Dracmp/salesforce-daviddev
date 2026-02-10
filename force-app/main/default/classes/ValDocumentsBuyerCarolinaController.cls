public without sharing class ValDocumentsBuyerCarolinaController {

    @AuraEnabled
    public static Valoracion__c getNotificationDate(Id recordId){
        List<Valoracion__c> lstVals = [SELECT NotificationDate__c, NotificationDateSent__c, Opportunity__r.Account.ComunidadAutonoma__pc FROM Valoracion__c WHERE Id = :recordId LIMIT 1];
        lstVals[0].NotificationDate__c = WorkingDaysService.addWorkingDays(lstVals[0].Opportunity__r.Account.ComunidadAutonoma__pc, lstVals[0].NotificationDate__c, 30);
        return lstVals[0];
    }

    @AuraEnabled
    public static INSSResolution__c getMedicalTribunalDate  (Id recordId){
        List<INSSResolution__c> lstResolution = [SELECT Id, MedicalCommittee__c, MedicalCommitteeSent__c FROM INSSResolution__c WHERE Valoration__c = :recordId LIMIT 1];
        if(lstResolution.isEmpty()) {
            List<Valoracion__c> val = [SELECT Id, Name FROM Valoracion__c WHERE Id = :recordId];
            lstResolution.add(new INSSResolution__c(
                    Name = (val[0].Name),
                    MedicalCommitteeSent__c = false,
                    Valoration__c = recordId
                ));
            insert lstResolution;
        }
        return lstResolution[0];
    }

    @AuraEnabled
    public static string getAccountName(Id recordId){
        return [SELECT Opportunity__r.Account.LastName FROM Valoracion__c where Id =:recordId].Opportunity__r.Account.LastName;
    }
    
    @AuraEnabled
    public static void updateValorationField(Id recordId, String value, String type, String fieldApiName) {
        ValStartDocumentsHelper.updateValorationField(recordId, value, type, fieldApiName);
    }

    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock0AttachmentsVisibility(Id recordId, Boolean notificationDateRequested, Boolean medicalTribunalDateRequested) {
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = new List<ValStartDocumentsHelper.AttachmentFile>();
        ValStartDocumentsHelper.getBlock0CarolinaAttachments(wrapper, recordId, notificationDateRequested, medicalTribunalDateRequested);
        return wrapper;
    }

    // Method that recieves a Valoracion__c sObject record and updated the Stage__c field to "Bloque 1"
    @AuraEnabled
    public static void updateValoracionStage(Id recordId){
        ValStartDocumentsHelper.updateValorationField(recordId, ValStartDocumentsHelper.VALORACION_BLOCK0_STAGE, 'text', 'Stage__c');
    }
}