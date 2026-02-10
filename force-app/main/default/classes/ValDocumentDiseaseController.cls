public without sharing class ValDocumentDiseaseController {
    
    @AuraEnabled
    public static DiseaseDetail__c getDiseaseInformation(String recordId){
        List<DiseaseDetail__c> lstDiseases  = ValDocumentDiseaseHelper.getValDiseaseDetails(recordId);
        return lstDiseases[0];
    }

    @AuraEnabled
    public static void updateDiseaseInformation(String recordId, String fieldToUpdate, String value, String type, Boolean finalQuestion, Boolean checkboxValue, String checkboxField) {
        ValDocumentDiseaseHelper.updateDiseaseInformation(recordId, fieldToUpdate, value, type, finalQuestion, checkboxValue, checkboxField);
    }

    @AuraEnabled
    public static ValDocumentDiseaseHelper.VisibleAttachments getDocumentAttachments(Id recordId) {
        return ValDocumentDiseaseHelper.getDiseaseAttachment(recordId);
    }

    @AuraEnabled
    public static ValDocumentDiseaseHelper.VisibleAttachments sendDiseaseAttachment(String fileAttachment, Id diseaseId, String diseaseName, String docType){
        List<DiseaseDetail__c> lstDiseases = [SELECT Valoracion__c FROM DiseaseDetail__c WHERE Id = :diseaseId];
        ValDocumentDiseaseHelper.VisibleAttachments wrapper = ValDocumentDiseaseHelper.createDocumentTypification(fileAttachment, lstDiseases[0].Valoracion__c, docType, diseaseName, diseaseId);
        return wrapper;

        // ValStartDocumentsHelper.VisibleAttachments wrapper = ValStartDocumentsHelper.createDocumentTypification(fileAttachment, lstDiseases[0].Valoracion__c, docType, diseaseName, diseaseId);
        // return wrapper;
    }
}