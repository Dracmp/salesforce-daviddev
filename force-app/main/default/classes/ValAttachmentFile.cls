public class ValAttachmentFile {
    @AuraEnabled public String name;
    @AuraEnabled public Boolean fileVisible;
    @AuraEnabled public Boolean fileNew;
    @AuraEnabled public Boolean fileInValidation;
    @AuraEnabled public Boolean fileValidated;
    @AuraEnabled public Boolean fileRejected;
    @AuraEnabled public String fileAttachmentName;
    @AuraEnabled public String documentTypificationId;
    @AuraEnabled public String contentDocumentId;
    @AuraEnabled public String diseaseDetailId;
    @auraEnabled public String buyerPersona;


    // ✅ CAMPOS EXTRA PARA LOS TEXTOS
    @AuraEnabled public String title;
    @AuraEnabled public String subtitle;
    @AuraEnabled public String body;
    @AuraEnabled public String bodyStrong;
    @AuraEnabled public String bodyAfterStrong;
    @AuraEnabled public String titleError;
    @AuraEnabled public String bodyError;
    @AuraEnabled public String strongBodyError;
    @AuraEnabled public String link;
    @AuraEnabled public String linkText;
    @AuraEnabled public String rejectedReason;
    @AuraEnabled public String rejectedReasonDescription;
    @AuraEnabled public String category;


    // ✅ Constructor corregido
    public ValAttachmentFile() {
        name = null;
        fileNew = true;
        fileInValidation = false;
        fileValidated = false;
        fileRejected = false;
        fileAttachmentName = '';
        fileVisible = true;
        category = '';
    }
}