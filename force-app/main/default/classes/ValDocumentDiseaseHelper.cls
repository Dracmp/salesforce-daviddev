public without sharing class ValDocumentDiseaseHelper {

    // Constants for Document Typification sObject types
    public static final String MEDICAL_REPORT_DOCUMENT_TYPIFICATION = 'Informe médico';

    // Constants for Document Typification sObject status
    public static final String PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION = 'Pendiente de validar';
    public static final String VALIDATED_STATUS_DOCUMENT_TYPIFICATION = 'Validado';
    public static final String REJECTED_STATUS_DOCUMENT_TYPIFICATION = 'Rechazado';

    // Method that receives a DiseaseDetail__c id and returns the record information
    public static List<DiseaseDetail__c> getValDiseaseDetails(String recordId) {
        return [SELECT Disease__r.Name, DiagnosisDate__c, Limitation__c, Last_Visit__c, Next_Visit__c, No_Next_Visit__c, Treatments__c, QuestionsAnswered__c
            FROM DiseaseDetail__c WHERE Id = :recordId];
    }

    // Method that receives a DiseaseDetail__c id, a DiseaseDetail__c field API name, the field value, the type of field and a boolean.
    // The method updates the record with the new field value and the QuestionsAnswered__c field with the boolean value
    public static void updateDiseaseInformation(String recordId, String fieldToUpdate, String value, String type, Boolean finalQuestion, Boolean checkboxValue, String checkboxField) {

        DiseaseDetail__c diseaseRecord = new DiseaseDetail__c(Id = recordId, QuestionsAnswered__c = finalQuestion);
        if(value != null) {
            if(type == 'date') {
                List<String> dateParts = value.split('-');  
                diseaseRecord.put(fieldToUpdate, Date.newInstance(Integer.valueOf(dateParts[0]), Integer.valueOf(dateParts[1]), Integer.valueOf(dateParts[2])));
    
            } else {
                diseaseRecord.put(fieldToUpdate, value);
            }
        }

        if(checkboxField != null) {
            diseaseRecord.put(checkboxField, checkboxValue);
        }
        update diseaseRecord;
    }


    public static VisibleAttachments getDiseaseAttachment(Id recordId) {
        List<DiseaseDetail__c> lstDiseases = [SELECT Id, Disease__r.Name, Valoracion__c FROM DiseaseDetail__c WHERE Id = :recordId];

        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();
        VisibleAttachments wrapper = new VisibleAttachments();
        wrapper = getDiseaseDocumentTypification(recordId, MEDICAL_REPORT_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType);

        wrapper.diseaseName = lstDiseases[0].Disease__r.Name;

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    public static VisibleAttachments getDiseaseDocumentTypification(Id diseaseId, String docType, Map<Id, String> mapDocumentsWithDocumentType) {

        List<DocumentTypification__c> wrapperDoc = [SELECT Id, Status__c, ReportType__c FROM DocumentTypification__c WHERE DiseaseDetail__c = :diseaseId AND Type__c = :docType ORDER BY LastModifiedDate ASC];
        VisibleAttachments wrapper = new VisibleAttachments();

        if(wrapperDoc.isEmpty()) {
            AttachmentFile wrapperFile = new AttachmentFile();
            wrapperFile.fileNew = true;
            wrapper.files.add(wrapperFile);

        } else {

            for(DocumentTypification__c doc : wrapperDoc) {

                AttachmentFile wrapperFile = new AttachmentFile();
                wrapperFile.fileNew = false;
                wrapperFile.name = docType;
                wrapperFile.fileVisible = true;
                wrapperFile.assistencialReport = doc.ReportType__c == 'Asistencial' ? true : false;
                wrapperFile.documentTypificationId = doc.Id;
            
                if(doc.Status__c == REJECTED_STATUS_DOCUMENT_TYPIFICATION) {
                    wrapperFile.fileRejected = true;
                    mapDocumentsWithDocumentType.put(doc.Id, docType);
        
                } if(doc.Status__c == PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION) {
                    wrapperFile.fileInValidation = true;
                    mapDocumentsWithDocumentType.put(doc.Id, docType);
        
                } if(doc.Status__c == VALIDATED_STATUS_DOCUMENT_TYPIFICATION) {
                    wrapperFile.fileValidated = true;
                    mapDocumentsWithDocumentType.put(doc.Id, docType);
                }

                wrapper.files.add(wrapperFile);
            }

            getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }
        return wrapper;
    }


    public static VisibleAttachments getAttachmentsFiles(Map<Id, String> mapDocumentsWithDocumentType, VisibleAttachments wrapper) {

        List<ContentDocumentLink> lstFileLinks = [SELECT Id, ContentDocument.Title, ContentDocument.FileExtension, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN :mapDocumentsWithDocumentType.keySet() ORDER BY ContentDocument.CreatedDate];
        
        // Save the Content Document Title in a map ordered by the type of document
        for(ContentDocumentLink fileLink : lstFileLinks) {
            for(AttachmentFile fileRecord : wrapper.files) {
                if(fileRecord.documentTypificationId == fileLink.LinkedEntityId) {
                    fileRecord.fileAttachmentName = fileLink.ContentDocument.Title;
                }
            }
        }
        return wrapper;
    }

    public static VisibleAttachments createDocumentTypification(String fileAttachment, Id valoracionId, String docType, String diseaseName, String diseaseId) { 

        List<Valoracion__c> lstVal = [SELECT Id, Opportunity__r.Account.FirstName, Opportunity__r.Account.LastName, Opportunity__r.AccountId FROM Valoracion__c
            WHERE Id = :valoracionId LIMIT 1];

        List<DocumentTypification> lstDocTypification = new List<DocumentTypification>();
        lstDocTypification = (List<DocumentTypification>) JSON.deserialize(fileAttachment, List<DocumentTypification>.class);

        VisibleAttachments wrapper = new VisibleAttachments();
        wrapper.diseaseName = diseaseName;

        List<DocumentTypification__c> lstDocumentTypification = new List<DocumentTypification__c>();
        for(DocumentTypification docRecord : lstDocTypification) {
            DocumentTypification__c doc = new DocumentTypification__c();
            doc.Type__c = docType;

            if(docRecord.fileName != null) {
                Integer extensionNum = docRecord.fileName.lastIndexOf('.');
                doc.Name = lstVal[0].Opportunity__r.Account.FirstName +' '+ lstVal[0].Opportunity__r.Account.LastName +' - '+ docRecord.fileName.left(extensionNum);
            } else {
                doc.Name = lstVal[0].Opportunity__r.Account.FirstName +' '+ lstVal[0].Opportunity__r.Account.LastName +' - '+ docType;
            }
            doc.DiseaseDetail__c = diseaseId;
            doc.Account__c = lstVal[0].Opportunity__r.AccountId;
            doc.Status__c = PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION;
            doc.Valoracion__c = valoracionId;
            lstDocumentTypification.add(doc);
            docRecord.id = doc.Id;

            AttachmentFile wrapperFile = new AttachmentFile();
            wrapperFile.fileNew = false;
            wrapperFile.fileRejected = false;
            wrapperFile.fileInValidation = true;
            wrapper.files.add(wrapperFile);
        }

        upsert lstDocumentTypification;

        for(Integer i = 0; i < lstDocumentTypification.size(); i++) {
            lstDocTypification[i].id = lstDocumentTypification[i].Id;
        }

        addContentDocument(lstDocTypification, lstVal[0].Id);

        return wrapper;
    }


    /*
    *
    *   PRIVATE METHODS
    *
    */
    // Method that receives the name and content of an attached file and the Id of a DocumentTypification__c sObject record.
    // The file is inserted as a DocumentTypification__c ContentDocument record and a ContentDocumentLink is created for the Content Document.
    private static void addContentDocument(List<DocumentTypification> docTypification, String valoracionId) {
        List<Network> net = [SELECT Id FROM Network WHERE Name = 'Campmany valoraciones'];

        Map<Id, Id> mapDocumentTypByDocument = new Map<Id, Id>();
        List<ContentVersion> insertContentVersion = new List<ContentVersion>();
        for(DocumentTypification doc : docTypification) {
            ContentVersion contVersion = new ContentVersion();
            Blob contentText = EncodingUtil.base64Decode(doc.fileContent);
            contVersion.VersionData = contentText;
            contVersion.Title = doc.fileName;
            contVersion.PathOnClient = doc.fileName;
            contVersion.NetworkId = net[0].Id;

            insertContentVersion.add(contVersion);
        }
        insert insertContentVersion;

        for(Integer i = 0; i < insertContentVersion.size(); i++) {
            mapDocumentTypByDocument.put(insertContentVersion[i].Id, docTypification[i].id);
        }

        List<ContentVersion> insertedContentVersion = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :mapDocumentTypByDocument.keyset()];

        List<ContentDocumentLink> lstDocLinks = new List<ContentDocumentLink>();
        for(ContentVersion contentDoc : insertedContentVersion) {
            ContentDocumentLink docLink = new ContentDocumentLink();
            docLink.LinkedEntityId = mapDocumentTypByDocument.get(contentDoc.Id);
            docLink.Visibility = 'AllUsers';
            docLink.ContentDocumentId = contentDoc.ContentDocumentId;
            lstDocLinks.add(docLink);
        }

        insert lstDocLinks;
    }


    /*
    **
    **   WRAPPER CLASSES
    **
    */
    public class AttachmentFile {
        @AuraEnabled public String name;
        @AuraEnabled public boolean fileVisible;
        @AuraEnabled public boolean fileNew;
        @AuraEnabled public boolean fileInValidation;
        @Auraenabled public boolean fileValidated;
        @Auraenabled public boolean fileRejected;
        @Auraenabled public String fileAttachmentName;
        @AuraEnabled public String documentTypificationId;
        @AUraEnabled public Boolean assistencialReport;

        AttachmentFile() {
            name = null;
            fileNew = true;
            fileInValidation = false;
            fileValidated = false;
            fileRejected = false;
            fileAttachmentName = '';
            assistencialReport = false;
        }
    }

    public class VisibleAttachments {
        @auraEnabled public List<AttachmentFile> files;
        @AuraEnabled public String diseaseName;

        public VisibleAttachments() {
            files = new List<AttachmentFile>();
        }
    }

    public class DocumentTypification {
        @AuraEnabled public String id;
        @AuraEnabled public String fileName;
        @AuraEnabled public String fileContent;
    }
}