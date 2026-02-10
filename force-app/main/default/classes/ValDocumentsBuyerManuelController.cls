public without sharing class ValDocumentsBuyerManuelController {

    // Method that recieves a Valoracion__c sObject record and updated the Stage__c field to "Bloque 1"
    @AuraEnabled
    public static void updateValoracionStage(Id recordId){
        ValStartDocumentsHelper.updateValorationField(recordId, ValStartDocumentsHelper.VALORACION_BLOCK0_STAGE, 'text', 'Stage__c');
    }
}