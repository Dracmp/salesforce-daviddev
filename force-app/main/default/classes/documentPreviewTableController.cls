public with sharing class documentPreviewTableController {
    @AuraEnabled(cacheable=true)
    public static List<DocumentWrapper> fetchDocuments(Id recordId, String objectApiName) {
        if (String.isEmpty(recordId) || String.isEmpty(objectApiName)) {
            throw new IllegalArgumentException('Invalid Record Id');
        }

        List<DocumentWrapper> documents = new List<DocumentWrapper>();

        if (objectApiName == 'Valoracion__c') {
            documents = getDocumentsByValoracion(recordId);
        } else if (objectApiName == 'CaseRecord__c') {
            documents = getDocumentsByCaseRecord(recordId);
        } else if (objectApiName == 'Case') {
            documents = getDocumentsByCase(recordId);
        }

        return documents;
    }

    private static List<DocumentWrapper> getDocumentsByValoracion(Id valoracionId) {
        return getDocumentsFromValoraciones(new List<Id>{ valoracionId });
    }

    private static List<DocumentWrapper> getDocumentsByCaseRecord(Id caseRecordId) {
        List<DocumentWrapper> documents = new List<DocumentWrapper>();

        List<CaseRecord__c> caseList = [
            SELECT Opportunity__c
            FROM CaseRecord__c
            WHERE Id = :caseRecordId
            LIMIT 1
        ];

        if (caseList.isEmpty()) {
            // Prevent crash if using test/fake ID
            return documents;
        }

        CaseRecord__c caseRecord = caseList[0];

        // Get documents directly related to CaseRecord (e.g., type "Escrito")
        List<DocumentTypification__c> caseDocuments = [
            SELECT Id, Name, Type__c, Status__c, CreatedDate, DocumentDate__c,
                   Specialty__c, ReportType__c, RejectedReason__c, Description__c,
                   GoogleDocUrl__c,
                   (SELECT ContentDocumentId FROM ContentDocumentLinks)
            FROM DocumentTypification__c
            WHERE CaseRecord__c = :caseRecordId
            ORDER BY CreatedDate DESC
        ];

        for (DocumentTypification__c doc : caseDocuments) {
            // For "Escrito" type, only GoogleDocUrl is needed (no ContentDocumentLinks required)
            if (doc.Type__c == 'Escrito' && doc.GoogleDocUrl__c != null) {
                String formattedCreatedDate = doc.CreatedDate != null
                    ? ((DateTime) doc.CreatedDate).format('yyyy-MM-dd')
                    : null;

                String formattedDocumentDate = doc.DocumentDate__c != null
                    ? ((DateTime) doc.DocumentDate__c).format('yyyy-MM-dd')
                    : null;

                documents.add(new DocumentWrapper(
                    doc.Id,
                    doc.Name,
                    doc.Type__c,
                    doc.Specialty__c,
                    doc.ReportType__c,
                    doc.Status__c,
                    formattedCreatedDate,
                    formattedDocumentDate,
                    null, // No ContentDocumentId for Escritos
                    doc.RejectedReason__c,
                    doc.Description__c,
                    doc.GoogleDocUrl__c
                ));
            }
        }

        // Also get documents from Valoraciones
        if (caseRecord.Opportunity__c != null) {
            List<Valoracion__c> valoraciones = [
                SELECT Id
                FROM Valoracion__c
                WHERE Opportunity__c = :caseRecord.Opportunity__c
            ];

            if (!valoraciones.isEmpty()) {
                List<Id> valoracionIds = new List<Id>();
                for (Valoracion__c val : valoraciones) {
                    valoracionIds.add(val.Id);
                }
                documents.addAll(getDocumentsFromValoraciones(valoracionIds));
            }
        }

        return documents;
    }

    private static List<DocumentWrapper> getDocumentsByCase(Id caseId) {
        Case caseRecord = [
            SELECT AccountId
            FROM Case
            WHERE Id = :caseId
            LIMIT 1
        ];

        if (caseRecord.AccountId != null) {
            List<Opportunity> opportunities = [
                SELECT Id
                FROM Opportunity
                WHERE AccountId = :caseRecord.AccountId
            ];

            if (!opportunities.isEmpty()) {
                List<Id> opportunityIds = new List<Id>();
                for (Opportunity opp : opportunities) {
                    opportunityIds.add(opp.Id);
                }

                List<Valoracion__c> valoraciones = [
                    SELECT Id
                    FROM Valoracion__c
                    WHERE Opportunity__c IN :opportunityIds
                ];

                if (!valoraciones.isEmpty()) {
                    List<Id> valoracionIds = new List<Id>();
                    for (Valoracion__c val : valoraciones) {
                        valoracionIds.add(val.Id);
                    }

                    return getDocumentsFromValoraciones(valoracionIds);
                }
            }
        }

        return new List<DocumentWrapper>();
    }

    private static List<DocumentWrapper> getDocumentsFromValoraciones(List<Id> valoracionIds) {
        List<DocumentWrapper> documents = new List<DocumentWrapper>();

        List<DocumentTypification__c> documentRecords = [
            SELECT Id, Name, Type__c, Status__c, CreatedDate, DocumentDate__c,
                   Specialty__c, ReportType__c, RejectedReason__c, Description__c,
                   GoogleDocUrl__c,
                   (SELECT ContentDocumentId FROM ContentDocumentLinks)
            FROM DocumentTypification__c
            WHERE Valoracion__c IN :valoracionIds
            ORDER BY CreatedDate DESC
        ];

        for (DocumentTypification__c doc : documentRecords) {
            if (!doc.ContentDocumentLinks.isEmpty()) {
                ContentDocumentLink link = doc.ContentDocumentLinks[0];

                String formattedCreatedDate = doc.CreatedDate != null
                    ? ((DateTime) doc.CreatedDate).format('yyyy-MM-dd')
                    : null;

                String formattedDocumentDate = doc.DocumentDate__c != null
                    ? ((DateTime) doc.DocumentDate__c).format('yyyy-MM-dd')
                    : null;

                documents.add(new DocumentWrapper(
                    doc.Id,
                    doc.Name,
                    doc.Type__c,
                    doc.Specialty__c,
                    doc.ReportType__c,
                    doc.Status__c,
                    formattedCreatedDate,
                    formattedDocumentDate,
                    link.ContentDocumentId,
                    doc.RejectedReason__c,
                    doc.Description__c,
                    doc.GoogleDocUrl__c
                ));
            }
        }

        return documents;
    }

    public class DocumentWrapper {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public String type;
        @AuraEnabled public String specialty;
        @AuraEnabled public String reportType;
        @AuraEnabled public String status;
        @AuraEnabled public String createdDate;
        @AuraEnabled public String documentDate;
        @AuraEnabled public String contentDocumentId;
        @AuraEnabled public String rejectedReason;
        @AuraEnabled public String description;
        @AuraEnabled public String googleDocUrl;

        public DocumentWrapper(String id, String name, String type, String specialty, String reportType, String status,
                               String createdDate, String documentDate, String contentDocumentId, String rejectedReason,
                               String description, String googleDocUrl) {
            this.id = id;
            this.name = name;
            this.type = type;
            this.specialty = specialty;
            this.reportType = reportType;
            this.status = status;
            this.createdDate = createdDate;
            this.documentDate = documentDate;
            this.contentDocumentId = contentDocumentId;
            this.rejectedReason = rejectedReason;
            this.description = description;
            this.googleDocUrl = googleDocUrl;
        }
    }
}