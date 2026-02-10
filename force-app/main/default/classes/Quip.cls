public class Quip {

    public Id templateId;
    public Id newDocId;
    public Boolean isPageLoaded;

    public String message {get;set;}
    public String opportunityId {get;set;}
    public String valueReturned {get;set;}
    public String reportId {get;set;}
    public String reportName {get;set;}
    public String recordObjectType {get;set;}
    public String recordId {
        get; 
        set {
            if (recordId == null) {
                isPageLoaded = true;
                recordId = value;
                setRecordId();
            }
        } 
    }

    public String baseUrl {get;set;}
    public Opportunity opportunity {get;set;}
    public CaseRecord__c expediente {get;set;}
    public Account account {get;set;}

    public List<String> urls {get;set;}
    public List<ExternalDocument__c> documents {get;set;}

    public Map<String, String> response;
    public Map<String, String> titleById {get;set;}

    public static final String CASERECORD_TYPE = 'CaseRecord__c'; 
    public static final String ACCOUNT_TYPE = 'Account'; 
    public static final String OPPORTUNITY_TYPE = 'Opportunity'; 
    public static final String ID = 'id'; 
    public static final String HTML = 'html'; 
    public static final String TITLE = 'title'; 
    private static final String TEMPLATE_WITH_REQUIRED_FIELDS = 'IhPIAzzLlbcG'; 
    private static final String MISSING_ID = 'missing id'; 
    private static final String OK = 'OK'; 
    private static final String QUIP = 'Quip'; 
    private static final String LINK = 'link'; 
    private static final String THREAD_CLASS = 'thread_class'; 
    private static final String CREATED_USEC = 'created_usec'; 

    public Quip() {
    }

    public void setRecordId() {
        if (isPageLoaded) {
            getDocuments();
            getRecordFieldValues();
        }
    }

    public void onLoad() {
         
        if (this.recordObjectType.equalsIgnoreCase(CASERECORD_TYPE)) {
            this.titleById = QuipCallout.getOptions(this.expediente);
            system.debug('Map Fied :: ' + this.titleById);
        } else if (this.recordObjectType.equalsIgnoreCase(OPPORTUNITY_TYPE)) {
            this.titleById = QuipCallout.getOptions(this.opportunity);
        } else {
            this.titleById = QuipCallout.getOptions(this.account);
        }
        this.baseUrl = URL.getSalesforceBaseUrl().toExternalForm();
   }

    public String buildQueryString(Set<String> templateFields, String targetObject, Id targetObjectId) {
        String query = 'SELECT ';
        for (String element : templateFields) {
            query += element + ', ';
        }
        if (templateFields.isEmpty() ) {
            query += 'Id';
        } else {
            query = query.removeEnd(', ');
        }
        query += ' FROM ' + targetObject + ' WHERE Id = \'' + targetObjectId + '\'';
        System.debug(query);
        return query;
    }

    public void createDocument() {
        if (this.reportId != null) {
            QuipTemplateValidation validation = new QuipTemplateValidation(
                this.reportName, 
                this.recordObjectType, 
                this.recordId
            );
            if (validation.validateRecord()) {
                doCreate();
            }
        }
        getDocuments();
    }

    private void doCreate() {
        this.response = QuipCallout.getThread(this.reportId);
        Map<String, String> changes = new Map<String, String>();
        if (this.recordObjectType.equalsIgnoreCase(CASERECORD_TYPE)) {
            changes = getChangesMap(this.expediente);
        } else if (this.recordObjectType.equalsIgnoreCase(OPPORTUNITY_TYPE)) {
            changes = getChangesMap(this.opportunity);
        } else {
            changes = getChangesMap(this.account);
        }
        String editedContent = QuipTemplateEditor.editContent(this.response.get(HTML), changes);
        this.response = QuipCallout.createThread(editedContent);
        QuipCallout.addToSaved(this.response.get(ID));
        insertExternalDocument();
    }

    private Map<String, String> getChangesMap(SObject record) {
        DescribeSObjectResult describeObject = SObjectRepository.getDescribeObject(this.recordObjectType);
        Set<String> templateFields = QuipChangesGenerator.getTemplateFields(this.response.get(HTML));
        SObject recordWithRelatedFields = Database.query(
            buildQueryString(templateFields, getRecordObjectName(record), record.Id)
        );
        return QuipChangesGenerator.getChangeSetRecord( 
            this.response.get(HTML), 
            SObjectRepository.getAllFieldsQueryString(describeObject), 
            recordWithRelatedFields 
        );
    }

    private String getRecordObjectName(SObject record) {
        return record.getSObjectType().getDescribe().getName();
    }

    private void getDocuments() {
        if (this.recordObjectType.equalsIgnoreCase(OPPORTUNITY_TYPE)) {
           this.documents = ExternalDocumentRepository.getOpportunityDocumentById(this.recordId, QUIP);
        }
        if (this.recordObjectType.equalsIgnoreCase(ACCOUNT_TYPE)) {
           this.documents = ExternalDocumentRepository.getAccountDocumentById(this.recordId, QUIP);
        }
        if (this.recordObjectType.equalsIgnoreCase(CASERECORD_TYPE)) {
           this.documents = ExternalDocumentRepository.getCaseRecordDocumentById(this.recordId, QUIP);
            system.debug('Document :: ' + documents);
        }
    }


    private void getRecordFieldValues() {
        if (this.recordObjectType.equalsIgnoreCase(CASERECORD_TYPE)) {
            this.expediente = (CaseRecord__c) SObjectRepository.getRecordAllFields(
                this.recordId, this.recordObjectType
            );
        } else if (this.recordObjectType.equalsIgnoreCase(OPPORTUNITY_TYPE)) {
            this.opportunity = (Opportunity) SObjectRepository.getRecordAllFields(
                this.recordId, this.recordObjectType
            );
        } else {
            this.account = (Account) SObjectRepository.getRecordAllFields(
                this.recordId, this.recordObjectType
            );
        }
    }

    private void insertExternalDocument() {
        ExternalDocument__c document = new ExternalDocument__c(
            DocumentName__c = this.response.get(ID),
            DisplayName__c = this.response.get(TITLE),
            URL__c = this.response.get(LINK),
            ContentType__c = this.response.get(THREAD_CLASS), 
            Created__c = this.response.get(CREATED_USEC),
            Service__c = QUIP
        );
        if (this.recordObjectType.equalsIgnoreCase(OPPORTUNITY_TYPE)) {
            document.Opportunity__c = this.recordId;
        } 
        if (this.recordObjectType.equalsIgnoreCase(ACCOUNT_TYPE)) {
            document.Account__c = this.recordId;
        } 
        if (this.recordObjectType.equalsIgnoreCase(CASERECORD_TYPE)) {
            document.CaseRecord__c = this.recordId;
        }
        insert document;
    }

    @RemoteAction
    public static RemoteActionResponse doDeleteDocument(String documentId) {
        RemoteActionResponse response;
        List<ExternalDocument__c> doomed = ExternalDocumentRepository.getQuipDocumentById(documentId);
        if (!doomed.isEmpty()) {
            QuipCallout.removeFromSaved(documentId);
            response = new RemoteActionResponse(RemoteActionResponse.SUCCESS, OK);
            delete doomed;
        } else {
            response = new RemoteActionResponse(RemoteActionResponse.ERROR, MISSING_ID);
        }
        return response;
    }

    public void setSelectedOptions() {
    }
}