public without sharing class ValDocumentsBuyerPabloController {
    
    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock2Attachments(Id recordId, Boolean hasDisability, Boolean hasDependency, Boolean hasLifeInsurance, Boolean workedAfterPension){
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = new List<ValStartDocumentsHelper.AttachmentFile>();
        wrapper = ValStartDocumentsHelper.getBlock2PabloAttachments(wrapper, recordId, hasDependency, hasDisability, hasLifeInsurance, workedAfterPension);
        return wrapper;
    }

    
    // Method that recieves a Valoracion__c sObject record and updated the Stage__c field to "Bloque 1"
    @AuraEnabled
    public static void updateValoracionStage(Id recordId){
        ValStartDocumentsHelper.updateValorationField(recordId, ValStartDocumentsHelper.VALORACION_BLOCK0_STAGE, 'text', 'Stage__c');
    }


    @AuraEnabled
    public static INSSResolution__c getINSSResolutionByValoration(Id recordId){
        List<INSSResolution__c> lstINSS = ValStartDocumentsHelper.getINSSResolutionByValoration(recordId);
        if(!lstINSS.isEmpty()) {
            return lstINSS[0];
        } else {
            return null;
        }
    }


    @AuraEnabled
    public static void updatePensionFields(Id recordId, Boolean value){
        Id inssId = [SELECT Id FROM INSSResolution__c WHERE Valoration__c = :recordId ORDER BY CreatedDate DESC LIMIT 1].Id;
        ValStartDocumentsHelper.updateINSSResolutionPensionFields(inssId, value);
    }

    @AuraEnabled
    public static Valoracion__c isIncreasePensionSent(Id valId) {
        List<Valoracion__c> lstVals = [SELECT IncreasePensionSent__c, HasDependency__c, HasDisability__c, HasLifeInsurance__c FROM Valoracion__c WHERE Id = :valId];
        return lstVals[0];
    }   

    @AuraEnabled
    public static INSSResolution__c createINSSResolution  (Id recordId){
        
        fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ INSSResolution__c.sObjectType});

        List<Valoracion__c> val = [SELECT Id, Name FROM Valoracion__c WHERE Id = :recordId];
        List<INSSResolution__c> resolution = [SELECT Id FROM INSSResolution__c WHERE Valoration__c = :recordId];

        if(resolution.isEmpty()){
            INSSResolution__c inss = new INSSResolution__c (
                Name = (val[0].Name +' - resolución INSS'),
                Valoration__c = recordId
            );

            uow.registerNew(inss);
            uow.commitWork();

            return inss;
        }else{
            return resolution[0];
        }   
    }
}