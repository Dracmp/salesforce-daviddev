public without sharing class ValDocumentsBuyerMauricioController {
    
    @AuraEnabled
    public static Valoracion__c getValoracionAccidentDate(Id recordId) {
        return [SELECT AccidentDate__c FROM Valoracion__c WHERE Id = :recordId LIMIT 1];
    }

    @AuraEnabled
    public static string getAccountName(Id recordId){
        return [SELECT Opportunity__r.Account.LastName FROM Valoracion__c where Id =:recordId].Opportunity__r.Account.LastName;
    }

    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock1Attachments(Id recordId, Boolean otherRegimesChecked) {
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = new List<ValStartDocumentsHelper.AttachmentFile>();
        ValStartDocumentsHelper.getBlock1MauricioAttachments(wrapper, recordId, otherRegimesChecked);
        return wrapper;
    }


    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock2Attachments(Id recordId, Boolean hasDisabilityChecked, Boolean hasDependencyChecked, Boolean hasLifeInsurance) {
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = new List<ValStartDocumentsHelper.AttachmentFile>();
        ValStartDocumentsHelper.getBlock2MauricioAttachments(wrapper, recordId, hasDisabilityChecked, hasDependencyChecked, hasLifeInsurance);
        return wrapper;
    }

    @AuraEnabled 
    public static boolean getOtherRegimes(Id recordId) {
        return [SELECT OtherRegimes__c FROM Valoracion__c WHERE Id = :recordId LIMIT 1].OtherRegimes__c;
    } 

    // Method that recieves a Valoracion__c sObject record and updated the Stage__c field to "Bloque 1"
    @AuraEnabled
    public static void updateValoracionStage(Id recordId){
        ValStartDocumentsHelper.updateValorationField(recordId, ValStartDocumentsHelper.VALORACION_PRE0_STAGE, 'text', 'Stage__c');
    }

    @AuraEnabled 
    public static void updateOtherRegimes(Id recordId, Boolean otherRegimes) {
        Valoracion__c val = new Valoracion__c(Id = recordId, OtherRegimes__c = otherRegimes);
        update val;
    }
}