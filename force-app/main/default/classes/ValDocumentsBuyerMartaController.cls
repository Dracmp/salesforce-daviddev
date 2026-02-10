public without sharing class ValDocumentsBuyerMartaController {

    @AuraEnabled
    public static string getAccountName(Id recordId){
        return [SELECT Opportunity__r.Account.FirstName FROM Valoracion__c where Id =:recordId].Opportunity__r.Account.FirstName;
    }
    
    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock1AttachmentsVisibility(Id recordId){
        List<ValStartDocumentsHelper.AttachmentFile> result = new List<ValStartDocumentsHelper.AttachmentFile>();
        result = ValStartDocumentsHelper.getBlock1MartaAttachments(result, recordId);
        return result;
    }


    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock2AttachmentsVisibility(Id recordId){
        List<ValStartDocumentsHelper.AttachmentFile> result = new List<ValStartDocumentsHelper.AttachmentFile>();
        result = ValStartDocumentsHelper.getBlock2MartaAttachments(result, recordId);
        return result;
    }


    @AuraEnabled
    public static void updateValoracionStage(Id recordId){
        ValStartDocumentsHelper.updateValorationField(recordId, ValStartDocumentsHelper.VALORACION_PRE0_STAGE, 'text', 'Stage__c');
    }
}