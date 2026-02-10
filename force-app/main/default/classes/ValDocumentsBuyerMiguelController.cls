public without sharing class ValDocumentsBuyerMiguelController {

    private static final String INSS_RESOLUTION_INCAPACITY_DOCUMENT = 'Resolución INSS';
    private static final String JUDGMENT_INCAPACITY_DOCUMENT = 'Sentencia';

    @AuraEnabled
    public static string getAccountName(Id recordId){
        return [SELECT Opportunity__r.Account.LastName FROM Valoracion__c where Id =:recordId].Opportunity__r.Account.LastName;
    }

    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock1AttachmentsVisibility(Id recordId){
        List<ValStartDocumentsHelper.AttachmentFile> result = new List<ValStartDocumentsHelper.AttachmentFile>();
        result = ValStartDocumentsHelper.getBlock1MiguelAttachments(result, recordId);
        return result;
    }


    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock2AttachmentsVisibility(Id recordId){
        List<ValStartDocumentsHelper.AttachmentFile> result = new List<ValStartDocumentsHelper.AttachmentFile>();
        result = ValStartDocumentsHelper.getBlock2MiguelAttachments(result, recordId);
        return result;
    }


    @AuraEnabled
    public static Valoracion__c isLossCauseSent(Id recordId){
        return [SELECT LossCauseSent__c, Incapacity__c, DeathCertificate__c, PermanentIncapacityDocument__c FROM Valoracion__c WHERE Id = :recordId][0];
    }

    @AuraEnabled
    public static void updateLossCauseFields(Id recordId, Boolean incapacity, Boolean deathCertificate){
        if(incapacity){
            ValStartDocumentsHelper.updateLossCauseFields(recordId, 'Incapacity__c');
        } else if(deathCertificate) {
            ValStartDocumentsHelper.updateLossCauseFields(recordId, 'DeathCertificate__c');
        }
    }


    // Method that recieves a Valoracion__c sObject record and updated the Stage__c field to "Bloque 1"
    @AuraEnabled
    public static void updateValoracionStage(Id recordId){
        ValStartDocumentsHelper.updateValorationField(recordId, ValStartDocumentsHelper.VALORACION_PRE0_STAGE, 'text', 'Stage__c');
    }

    @AuraEnabled
    public static void updateIncapacityDocumentType(Id recordId, Boolean inssResolution, Boolean judgment){
        update new Valoracion__c(
            Id = recordId,
            PermanentIncapacityDocument__c = inssResolution ? INSS_RESOLUTION_INCAPACITY_DOCUMENT : judgment ? JUDGMENT_INCAPACITY_DOCUMENT : null
        );
    }
}