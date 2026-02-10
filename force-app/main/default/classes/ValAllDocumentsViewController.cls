public without sharing class ValAllDocumentsViewController {

    @AuraEnabled
    public static DocumentTypificationTriggerHelper.ValorationDocuments getRequiredDocuments(Id recordId) {
        // Get record details
        Valoracion__c val = [SELECT Id, BuyerPersona__c, Stage__c, OtherRegimes__c, HasDependency__c, HasDisability__c, 
            HasLifeInsurance__c, Incapacity__c, DeathCertificate__c, Regimen_SS__c,PermanentIncapacityDocument__c
            FROM Valoracion__c WHERE Id = :recordId
        ];

        return DocumentTypificationTriggerHelper.getAllRequiredDocuments(val);
    }
    
    @AuraEnabled
    public static List<DocumentWrapper> getValorationDocuments(Id recordId) {

        // Get record details
        Valoracion__c val = [SELECT Id, BuyerPersona__c, Stage__c, OtherRegimes__c, HasDependency__c,
            HasDisability__c, HasLifeInsurance__c, Incapacity__c, DeathCertificate__c, Regimen_SS__c, PermanentIncapacityDocument__c
            FROM Valoracion__c WHERE Id = :recordId
        ];

        DocumentTypificationTriggerHelper.ValorationDocuments documents = DocumentTypificationTriggerHelper.getAllRequiredDocuments(val);

        List<String> allDocuments = new List<String>();
        allDocuments.addAll(documents.block0Docs);
        allDocuments.addAll(documents.block1Docs);
        allDocuments.addAll(documents.block2Docs);

        List<String> allDiseases = new List<String>();
        allDiseases.addAll(documents.block3Docs);


        Map<String, List<DocumentTypification__c>> mapDocsByType = new Map<String, List<DocumentTypification__c>>();
        for(DocumentTypification__c doc : [SELECT Id, Type__c, Status__c, LastPayroll__c, ReportType__c FROM DocumentTypification__c 
        WHERE Valoracion__c = :recordId AND Type__c IN :allDocuments]) {
            List<DocumentTypification__c> lstDocs = mapDocsByType.get(doc.Type__c) != null ? mapDocsByType.get(doc.Type__c) : new List<DocumentTypification__c>();
            lstDocs.add(doc);
            mapDocsByType.put(doc.Type__c, lstDocs);
        }

        for(DocumentTypification__c doc : [SELECT Id, Type__c, Status__c, LastPayroll__c, ReportType__c, DiseaseDetail__r.Disease__r.Name FROM DocumentTypification__c 
        WHERE Valoracion__c = :recordId AND DiseaseDetail__r.Disease__r.Name IN :allDiseases]) {
            List<DocumentTypification__c> lstDocs = mapDocsByType.get(doc.DiseaseDetail__r.Disease__r.Name) != null ? mapDocsByType.get(doc.DiseaseDetail__r.Disease__r.Name) : new List<DocumentTypification__c>();
            lstDocs.add(doc);
            mapDocsByType.put(doc.DiseaseDetail__r.Disease__r.Name, lstDocs);
        }
      
        Set<String> assistanceOk = new Set<String>();
        List<DocumentWrapper> documentTypifications = new List<DocumentWrapper>();
        for(String docType : allDocuments) {
            DocumentWrapper document = new DocumentWrapper();
            document.docType = docType;

            if(mapDocsByType.get(docType) == null) {
                document.fileNew = true;

            } else {

                for(DocumentTypification__c doc : mapDocsByType.get(docType)) {

                    if((docType == DocumentTypificationTriggerHelper.PAYROLLS_DOCUMENT_TYPIFICATION && doc.LastPayroll__c) ||
                    (docType == DocumentTypificationTriggerHelper.MEDICAL_REPORT_DOCUMENT_TYPIFICATION && doc.ReportType__c == DocumentTypificationTriggerHelper.ASSISTANCE_REPORT_TYPE) ||
                    (docType != DocumentTypificationTriggerHelper.PAYROLLS_DOCUMENT_TYPIFICATION && docType != DocumentTypificationTriggerHelper.MEDICAL_REPORT_DOCUMENT_TYPIFICATION)) {

                        if(!document.fileValidated) {
                            document.fileValidated = doc.Status__c == DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION ? true : false;
                            document.fileInValidation = doc.Status__c == DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION ? true : false;
                            document.fileRejected = doc.Status__c == DocumentTypificationTriggerHelper.REJECTED_STATUS_DOCUMENT_TYPIFICATION ? true : false;
                            document.fileNew = false;
                            if(document.fileValidated == true && docType == DocumentTypificationTriggerHelper.MEDICAL_REPORT_DOCUMENT_TYPIFICATION) assistanceOk.add(docType);
                        }

                    } else if(docType == DocumentTypificationTriggerHelper.PAYROLLS_DOCUMENT_TYPIFICATION && !doc.LastPayroll__c && !document.fileValidated) {
                        document.fileInValidation = doc.Status__c == DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION ? true : false;
                        document.fileNew = doc.Status__c == DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION ? false : true;
                    }
                
                }
            }
            documentTypifications.add(document);
        }

        for(String docType : allDiseases) {
            DocumentWrapper document = new DocumentWrapper();
            document.docType = docType;

            if(mapDocsByType.get(docType) == null) {
                document.fileNew = true;

            } else {

                for(DocumentTypification__c doc : mapDocsByType.get(docType)) {

                    if(doc.ReportType__c == DocumentTypificationTriggerHelper.ASSISTANCE_REPORT_TYPE) {

                        if(!document.fileValidated) {
                            document.fileValidated = doc.Status__c == DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION ? true : false;
                            document.fileInValidation = doc.Status__c == DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION ? true : false;
                            document.fileRejected = doc.Status__c == DocumentTypificationTriggerHelper.REJECTED_STATUS_DOCUMENT_TYPIFICATION ? true : false;
                            document.fileNew = false;
                            if(document.fileValidated == true) assistanceOk.add(docType);
                        }

                    } else if(doc.ReportType__c != DocumentTypificationTriggerHelper.ASSISTANCE_REPORT_TYPE && !document.fileValidated) {
                        document.fileInValidation = doc.Status__c == DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION ? true : false;
                        document.fileNew = doc.Status__c == DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION ? false : true;
                    }

                    if(doc.Status__c != DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION && assistanceOk.contains(docType)){
                        document.fileNew = false;
                        document.fileValidated = true;
                    }
                
                }
            }
            documentTypifications.add(document);
        }

        return documentTypifications;
    }


    /*
    *
    *   WRAPPERS
    *
    */
    public class DocumentWrapper {
        @AuraEnabled public boolean fileValidated;
        @AuraEnabled public boolean fileInValidation;
        @AuraEnabled public boolean fileRejected;
        @AuraEnabled public boolean fileNew;
        @AuraEnabled public String docType;

        public DocumentWrapper() {
            fileValidated = false;
            fileInValidation = false;
            fileRejected = false;
            fileNew = false;
        }
    }
}