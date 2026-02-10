global without sharing class ValAttachmentCardController {

    @AuraEnabled
    public static ValAttachmentFile sendDocumentAttachment(String fileName, String fileContent, String strWrapper, Id valoracionId, String docType) {
        return ValAttachmentCardHelper.createDocumentTypification(fileName, fileContent, strWrapper, valoracionId, docType);
    }

    @AuraEnabled
    public static List<ValAttachmentFile> sendMultipleDocumentAttachment(String fileAttachment, Id recordId, String docType) {
        return ValAttachmentCardHelper.createMultipleDocumentsTypification(fileAttachment, recordId, docType);
    }

    @AuraEnabled
    public static List<ValAttachmentFile> getDocumentTypification(String recordId, String docType) {
        return ValAttachmentCardHelper.getDocumentTypification(recordId, docType);
    }

    @AuraEnabled
    public static ValAttachmentFile sendDiseaseDocumentAttachment(String fileName, String fileContent, String strWrapper, Id valoracionId, String docType, Id diseaseDetailId) {
        return ValAttachmentCardHelper.createDocumentTypification(fileName, fileContent, strWrapper, valoracionId, docType, diseaseDetailId);
    }

    @AuraEnabled
    public static List<ValAttachmentFile> getAllDiseaseDocuments(String valoracionId) {
        return ValAttachmentCardHelper.getAllDiseaseDocuments(valoracionId);
    }
}