public with sharing class GoogleCloudUploader {

    private static final String MISSING_ID = 'Missing document Id';
    private static final String OK = 'Ok';
    private static final String NOT_UPLOADED = 'El documento no fue cargado';
    private static final String NOT_FOUND = 'Registro no encontrado';
    private static final String CREATE_TASK_FAILURE = 'No se pudo crear la tarea';
    private static final String ALREADY_EXISTS = 'El documento ya existe';
    private static final String TASK_SUBJECT = 'Documento sometido para validación.';
    private static final String VISITA_TYPE = 'Visit__c';
    private static final String CONSULTATION_TYPE = 'Consultation__c';
    private static final String ACCOUNT_TYPE = 'Account';
    private static final String CLOUD = 'Cloud';
    private static final String OTHER = 'Other';

    public Boolean isReady;

    public List<ExternalDocument__c> documents {get;set;}
    public String baseUrl {get;set;}
    public CaseRecord__c record {get;set;}
    public Opportunity opportunity {get;set;}
    public Account account {get;set;}
    public String maxStringSize {get;set;}
    public String maxFileSize {get;set;}
    public String chunkSize {get;set;}
	public String objectType {get;set;}
	public String recordId {
        get; 
        set {
            if (recordId == null) {
                isReady = true;
                recordId = value;
                getDocuments();
            }
        } 
    }

	public GoogleCloudUploader() {
        DocumentUploader__c uploaderSettings = DocumentUploader__c.getOrgDefaults();
        this.maxStringSize = String.valueOf(uploaderSettings.maxStringSize__c);
        this.maxFileSize = String.valueOf(uploaderSettings.maxFileSize__c);
        this.chunkSize = String.valueOf(uploaderSettings.chunkSize__c);
        this.baseUrl = URL.getSalesforceBaseUrl().toExternalForm();
    }

    public void getDocuments() {
        if (isReady) {
            if (this.objectType.equalsIgnoreCase(Quip.OPPORTUNITY_TYPE)) {
                this.documents = ExternalDocumentRepository.getOpportunityDocumentById(this.recordId, CLOUD);
                this.opportunity = (Opportunity) SObjectRepository.getRecordAllFields(this.recordId, this.objectType);
            } else if (this.objectType.equalsIgnoreCase(Quip.CASERECORD_TYPE)) {
                this.documents = ExternalDocumentRepository.getCaseRecordDocumentById(this.recordId, CLOUD);
                this.record = (CaseRecord__c) SObjectRepository.getRecordAllFields(this.recordId, this.objectType);
            } else if (this.objectType.equalsIgnoreCase(VISITA_TYPE)) {
                this.documents = ExternalDocumentRepository.getVisitDocumentById(this.recordId, CLOUD);
            } else if (this.objectType.equalsIgnoreCase(CONSULTATION_TYPE)) {
                this.documents = ExternalDocumentRepository.getConsultDocumentById(this.recordId, CLOUD);
            } else if (this.objectType.equalsIgnoreCase(Quip.ACCOUNT_TYPE)) { //Ankit 03-16-2021 Changes do for Account tab Add "Valorar" button related.
                this.documents = ExternalDocumentRepository.getAccountDocumentById(this.recordId, CLOUD);
                this.account = (Account) SObjectRepository.getRecordAllFields(this.recordId, this.objectType);
            }
        }
    }

    @RemoteAction
    public static RemoteActionResponse doUploadDocument(Id parentId, String documentBody, String documentName, 
        String documentId, Integer fileSize, String field, String userProvidedName) {
            system.debug('userProvidedName:: '+userProvidedName);
            system.debug('field Name::'+field);
        if ( CaseRecordService.isCaseRecord(parentId) || OpportunityService.isOpportunity(parentId) || AccountService.isAccount(parentId)) {
            SelectedDocumentValidation fieldValidation = new SelectedDocumentValidation(
                parentId, parentId.getSObjectType().getDescribe().getName(), field);
            system.debug('fieldValidation::'+fieldValidation.validate());
            if (fieldValidation.validate()) {
                String displayName = '';
                if (parentId.getSObjectType().getDescribe().getName().equalsIgnoreCase(Quip.CASERECORD_TYPE)) {
                    displayName = CaseRecordService.getDisplayName(field, documentName, userProvidedName);
                } else if (parentId.getSObjectType().getDescribe().getName().equalsIgnoreCase(Quip.OPPORTUNITY_TYPE)) {
                    displayName = OpportunityService.getDisplayName(field, documentName, userProvidedName);
                } else if (parentId.getSObjectType().getDescribe().getName().equalsIgnoreCase(Quip.ACCOUNT_TYPE)){ //Ankit 03-16-2021 Changes do for Account tab Add "Valorar" button related.
                    displayName = AccountService.getDisplayName(field, documentName, userProvidedName);
                }
                GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator(
                    parentId, documentBody, documentName, documentId, fileSize, displayName, field);
                RemoteActionResponse result = creator.upload();
                if (!field.equalsIgnoreCase(OTHER)) {
                    if (parentId.getSObjectType().getDescribe().getName().equalsIgnoreCase(Quip.CASERECORD_TYPE)) {
                        System.debug(parentId  + ' ' + field);
                        CaseRecordService.updateRecord(parentId, field);
                    } else if (parentId.getSObjectType().getDescribe().getName().equalsIgnoreCase(Quip.OPPORTUNITY_TYPE)){
                        OpportunityService.updateRecord(parentId, field);
                    } else{ //Ankit 03-16-2021 Changes do for Account tab Add "Valorar" button related.
                        AccountService.updateRecord(parentId, field);
                    }
                }
                return result;
            } else {
                return new RemoteActionResponse(RemoteActionResponse.ERROR, fieldValidation.getMissindFields());
            } 
        } else {
            GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator(parentId, documentBody, 
                documentName, documentId, fileSize, null, field);
            return creator.upload();
        }
    }

	@RemoteAction
    public static RemoteActionResponse createResumableUpload(Id parentId, String documentName, 
        Integer fileSize, String field, String userProvidedName) {
        String displayName = getDisplayName(parentId, field, documentName, userProvidedName);
        if ( CaseRecordService.isCaseRecord(parentId) || OpportunityService.isOpportunity(parentId) || AccountService.isAccount(parentId) ) {
            SelectedDocumentValidation fieldValidation = new SelectedDocumentValidation(
                parentId, parentId.getSObjectType().getDescribe().getName(), field
            );
            if (fieldValidation.validate()) {
                GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator(
                    parentId, documentName, fileSize, field, displayName
                );
                RemoteActionResponse result = creator.upload();
                if (!field.equalsIgnoreCase(OTHER)) {
                    if (parentId.getSObjectType().getDescribe().getName().equalsIgnoreCase(Quip.CASERECORD_TYPE)) {
                        System.debug(parentId  + ' ' + field);
                        CaseRecordService.updateRecord(parentId, field);
                    } else if (parentId.getSObjectType().getDescribe().getName().equalsIgnoreCase(Quip.OPPORTUNITY_TYPE)) {
                        OpportunityService.updateRecord(parentId, field);
                    } else{ //Ankit 03-16-2021 Changes do for Account tab Add "Valorar" button related.
                        AccountService.updateRecord(parentId, field);
                    }
                }
                return result;
            } else {
                return new RemoteActionResponse(RemoteActionResponse.ERROR, fieldValidation.getMissindFields());
            } 
        } else {
            GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator(
                parentId, documentName, fileSize, field, displayName
            );
            return creator.upload();
        }
    }

    @RemoteAction
    public static RemoteActionResponse continueResumableUpload(Id parentId, String documentBody, 
        String documentName, String locationUrl, Integer startByte, Integer endByte, Integer fileSize, 
        String field, String userProvidedName) {
        String displayName = getDisplayName(parentId, field, documentName, userProvidedName);
        if ( CaseRecordService.isCaseRecord(parentId) ) {
            GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator(parentId, documentBody, 
                documentName, null, locationUrl, startByte, endByte, fileSize, field, displayName);
            return creator.upload();
        } else {
            GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator(parentId, documentBody, 
                documentName, null, locationUrl, startByte, endByte, fileSize, field, displayName);
            return creator.upload();
        }
    }

    @RemoteAction
    public static RemoteActionResponse doDeleteDocument(Id documentId, String name, Id recordId) {
        RemoteActionResponse response;
        List<ExternalDocument__c> doomed = ExternalDocumentRepository.getDocumentById(documentId);
        if (!doomed.isEmpty()) {
            GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator(doomed[0].DocumentName__c);
            response = creator.remove();
        } else {
            response = new RemoteActionResponse(RemoteActionResponse.ERROR, MISSING_ID);
        }
        delete doomed;
        if ( CaseRecordService.isCaseRecord(recordId) ) {
            CaseRecordService.updateCaseRecordCheckbox(recordId, name, recordId);
        } else if (OpportunityService.isOpportunity(recordId)) {
            OpportunityService.updateOpportunityCheckbox(recordId, name, recordId);
        } else if (AccountService.isAccount(recordId)){ //Ankit 03-16-2021 Changes do for Account tab Add "Valorar" button related.
            AccountService.updateAccountCheckbox(recordId, name, recordId);
        }
        return response;
    }

    @RemoteAction
    public static RemoteActionResponse createTaskForRecordOwner(Id opportunityId) {
        RemoteActionResponse response;
        List<Opportunity> opportunities = OpportunityRepository.getOpportunityById(opportunityId);
        if (opportunities.isEmpty()) {
            response = new RemoteActionResponse(RemoteActionResponse.ERROR, NOT_FOUND);
        } else {
            //opportunities[0].LeadState__c = '[MQL] - En valoración';
            Task task = new Task(
                Subject = TASK_SUBJECT,
                OwnerId = getValorarUserId(),
                WhatId = opportunityId,
                Status = 'Open',
                Priority = 'Normal',
                ActivityDate = Date.Today()
            );
            try {
                insert task;
                update opportunities[0];
                response = new RemoteActionResponse(RemoteActionResponse.SUCCESS, OK);
            } catch(Exception e) {
                response = new RemoteActionResponse(RemoteActionResponse.ERROR, CREATE_TASK_FAILURE);
                response.message = e.getMessage();
            }   
        }
        return response;
    } 
    //Ankit 03-16-2021 Changes do for Account tab Add "Valorar" button related.
	@RemoteAction
    public static RemoteActionResponse createTaskForRecordOwnerByAccount(Id accountId) {
        RemoteActionResponse response;
        List<Account> account = AccountRepository.getAccountById(accountId);
        if (account.isEmpty()) {
            response = new RemoteActionResponse(RemoteActionResponse.ERROR, NOT_FOUND);
        } else {
            Task task = new Task(
                Subject = TASK_SUBJECT,
                OwnerId = getValorarUserId(),
                WhatId = accountId,
                Status = 'Open',
                Priority = 'Normal',
                ActivityDate = Date.Today()
            );
            try {
                insert task;
                response = new RemoteActionResponse(RemoteActionResponse.SUCCESS, OK);
            } catch(Exception e) {
                response = new RemoteActionResponse(RemoteActionResponse.ERROR, CREATE_TASK_FAILURE);
                response.message = e.getMessage();
            }   
        }
        return response;
    }
    private static String getDisplayName(Id parentId, String field, String documentName, String userProvidedName) {
        String displayName = '';
        if (parentId.getSObjectType().getDescribe().getName().equalsIgnoreCase(Quip.CASERECORD_TYPE)) {
            displayName = CaseRecordService.getDisplayName(field, documentName, userProvidedName);
        } else if (parentId.getSObjectType().getDescribe().getName().equalsIgnoreCase(Quip.OPPORTUNITY_TYPE)) {
            displayName = OpportunityService.getDisplayName(field, documentName, userProvidedName);
        } else if (parentId.getSObjectType().getDescribe().getName().equalsIgnoreCase(Quip.ACCOUNT_TYPE)){ //Ankit 03-16-2021 Changes do for Account tab Add "Valorar" button related.
             displayName = AccountService.getDisplayName(field, documentName, userProvidedName);
        }
        return displayName;
    }

    private static Id getValorarUserId() {
        Valorador__c valorarSettings = Valorador__c.getOrgDefaults();
        String dayOfTheWeek = Datetime.now().format('u');
        if (dayOfTheWeek == '1') {
            return valorarSettings.Monday__c;
        } else if (dayOfTheWeek == '2') {
            return valorarSettings.Tuesday__c;
        } else if (dayOfTheWeek == '3') {
            return valorarSettings.Wednesday__c;
        } else if (dayOfTheWeek == '4') {
            return valorarSettings.Thursday__c;
        } else if (dayOfTheWeek == '5') {
            return valorarSettings.Friday__c;
        } else {
            return null;
        }
    }
}