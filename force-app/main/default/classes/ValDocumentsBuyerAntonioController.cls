public without sharing class ValDocumentsBuyerAntonioController {
    
    // This method gets returns a wrapper with the screen that should load in the -ValStartDocuments- LWC
    @AuraEnabled
    public static ValStartDocumentsHelper.AvailableBlocksWrapper getDefaultScreen(Id valoracionId){

        ValStartDocumentsHelper.AvailableBlocksWrapper result = new ValStartDocumentsHelper.AvailableBlocksWrapper();
        result = ValStartDocumentsHelper.getValoracionScreen(valoracionId, result);
        return result;
    }

    @AuraEnabled
    public static List<DiseaseDetail__c> getValorationDiseases(String valId) {
        return ValStartDocumentsHelper.getValorationDiseases(valId);
    }

    // This method gets returns a wrapper with the Document Typifications that should be visible in the -ValDocumentsBuyerAntonioBlock1- LWC
    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock1AttachmentsVisibility(Id valoracionid, Boolean otherRegimesChecked){

        List<ValStartDocumentsHelper.AttachmentFile> result = new List<ValStartDocumentsHelper.AttachmentFile>();
        result = ValStartDocumentsHelper.getBlock1Attachments(result, valoracionid, otherRegimesChecked);
        return result;
    }

    // This method gets returns a wrapper with the Document Typifications that should be visible in the -ValDocumentsBuyerAntonioBlock2- LWC
    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock2AttachmentsVisibility(Id valoracionid, Boolean hasDisabilityChecked, Boolean hasDependencyChecked, Boolean hasLifeInsurance){

        List<ValStartDocumentsHelper.AttachmentFile> result = new List<ValStartDocumentsHelper.AttachmentFile>();
        result = ValStartDocumentsHelper.getBlock2Attachments(result, valoracionId, hasDisabilityChecked, hasDependencyChecked, hasLifeInsurance) ;
        return result;
    }


    @AuraEnabled
    public static Boolean diseaseQuestionsAnswered(Id recordId){
        List<DiseaseDetail__c> lstDiseases = [SELECT Id, QuestionsAnswered__c FROM DiseaseDetail__c WHERE Valoracion__c = :recordId];
        
        if(!lstDiseases.isEmpty()) {
            for(DiseaseDetail__c disease : lstDiseases) {
                if(!disease.QuestionsAnswered__c) {
                    return false;
                }
            }
            return true;
            
        } else {
            return false;
        }
    }


    @AuraEnabled
    public static string getAccountName(Id recordId){
        return [SELECT Opportunity__r.Account.LastName FROM Valoracion__c where Id =:recordId].Opportunity__r.Account.LastName;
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
    public static void updateIncreasePensionFields(Id valId, Boolean hasDisabilityChecked, Boolean hasDependencyChecked, Boolean hasLifeInsurance){
        ValStartDocumentsHelper.updateIncreasePensionFields(valId, hasDisabilityChecked, hasDependencyChecked, hasLifeInsurance);
    }

    @AuraEnabled 
    public static void updateQuestionsAnswered(Id recordId) {
        DiseaseDetail__c disease = new DiseaseDetail__c(Id = recordId, QuestionsAnswered__c = true);
        update disease;
    }

    @AuraEnabled 
    public static void updateOtherRegimes(Id recordId, Boolean otherRegimes) {
        Valoracion__c val = new Valoracion__c(Id = recordId, OtherRegimes__c = otherRegimes);
        update val;
    }

    @AuraEnabled
    public static ValStartDocumentsHelper.IncreasePensionWrapper isIncreasePensionSent(Id valId) {
        List<Valoracion__c> lstVals = [SELECT IncreasePensionSent__c, HasDependency__c, HasDisability__c, HasLifeInsurance__c FROM Valoracion__c WHERE Id = :valId];

        ValStartDocumentsHelper.IncreasePensionWrapper wrapper = new ValStartDocumentsHelper.IncreasePensionWrapper();
        wrapper.increasePensionSent = lstVals[0].IncreasePensionSent__c;
        wrapper.hasDependency = lstVals[0].HasDependency__c;
        wrapper.hasDisability = lstVals[0].HasDisability__c;
        wrapper.hasLifeInsurance = lstVals[0].HasLifeInsurance__c;

        return wrapper;
    }

    @AuraEnabled
    public static Valoracion__c getValorationResult(Id recordId) {

        Valoracion__c val = [SELECT Id, ExpectedGrade__c, ExpectedPension__c, NegativeValorationReason__c, NextSteps__c, ResultsMessage__c, ResultsExplanation__c, ResultsNextSteps__c, ResultsBenefits__c, BuyerPersona__c 
            FROM Valoracion__c WHERE Id = :recordId];

        return val;
    }
}