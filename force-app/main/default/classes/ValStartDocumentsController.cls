public without sharing class ValStartDocumentsController {

    @AuraEnabled
    public static Id getUserValoration(){
        return ValStartDocumentsHelper.getAccountValoration();
    }

    @AuraEnabled
    public static string getAccountName(Id recordId){
        return [SELECT Opportunity__r.Account.FirstName FROM Valoracion__c where Id = :recordId].Opportunity__r.Account.FirstName;
    }
    
    // This method gets returns a wrapper with the buyer that should load in the -ValStartDocuments- LWC
    @AuraEnabled
    public static ValStartDocumentsHelper.AvailableBuyerPersonaWrapper getBuyerPersona(Id valoracionId){
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = new ValStartDocumentsHelper.AvailableBuyerPersonaWrapper();
        result = ValStartDocumentsHelper.getBuyerPersona(valoracionId, result);
        return result;
    }
}