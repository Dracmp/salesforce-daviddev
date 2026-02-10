public without sharing class ValDocumentsBuyerAlfredoController {

    public static final String INSS_RESOLUTION_INCAPACITY_DOCUMENT = 'Resolución INSS';
    public static final String JUDGMENT_INCAPACITY_DOCUMENT = 'Sentencia';
    
    @AuraEnabled
    public static string getAccountName(Id recordId){
        return [SELECT Opportunity__r.Account.LastName FROM Valoracion__c where Id =:recordId].Opportunity__r.Account.LastName;
    }
    
    // Method that recieves a Valoracion__c sObject record and updated the Stage__c field to "Bloque 1"
    @AuraEnabled
    public static void updateValoracionStage(Id recordId){
        ValStartDocumentsHelper.updateValorationField(recordId, ValStartDocumentsHelper.VALORACION_PRE0_STAGE, 'text', 'Stage__c');
    }


    @AuraEnabled
    public static Valoracion__c getChildrenNumber(Id recordId) {
        return [SELECT ChildrenNumber__c, PermanentIncapacityDocument__c FROM Valoracion__c WHERE Id = :recordId LIMIT 1];
    }


    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock1AttachmentsVisibility(Id recordId){
        List<ValStartDocumentsHelper.AttachmentFile> result = new List<ValStartDocumentsHelper.AttachmentFile>();
        result = ValStartDocumentsHelper.getBlock1AlfredoAttachments(result, recordId);
        return result;
    }

    @AuraEnabled
    public static void updateIncapacityDocumentType(Id recordId, Boolean inssResolution, Boolean judgment){
        update new Valoracion__c(
            Id = recordId,
            PermanentIncapacityDocument__c = inssResolution ? INSS_RESOLUTION_INCAPACITY_DOCUMENT : judgment ? JUDGMENT_INCAPACITY_DOCUMENT : null
        );
    }
}