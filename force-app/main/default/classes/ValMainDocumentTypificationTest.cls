@IsTest
private class ValMainDocumentTypificationTest {
    
    @TestSetup
    static void makeData(){
        
        Account acct = new Account(
            FirstName = 'Account',
            LastName = 'Test',
            PersonBirthdate = System.today() + 1,
            PersonEmail = 'testemail@gmail.com',
            DNI__pc = '12345678F'
        );
        insert acct;

        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = acct.Id,
            CloseDate = System.today() + 1,
            StageName = 'Analysing'
        );
        insert opp;

        Valoracion__c val = new Valoracion__c(
            Name = 'Test Valoracion',
            Opportunity__c = opp.Id,
            BuyerPersona__c = 'persona_1',
            Stage__c = 'Bloque 1',
            Regimen_SS__c = DocumentTypificationTriggerHelper.PASIVE_CLASSES_ACCOUNT_REGIME_SS
        );
        insert val;

        Disease__c disease = new Disease__c(
            Name = 'Test Disease'
        );
        insert disease;

        DiseaseDetail__c diseaseDetail = new DiseaseDetail__c(
            Name = 'Test Disease',
            Valoracion__c = val.Id,
            Disease__c = disease.Id,
            Account__c = acct.Id,
            Opportunity__c = opp.Id
        );
        insert diseaseDetail;

        DiseaseDetail__c diseaseDetail2 = new DiseaseDetail__c(
            Name = 'Test Disease 2',
            Valoracion__c = val.Id,
            Disease__c = disease.Id,
            Account__c = acct.Id,
            Opportunity__c = opp.Id
        );
        insert diseaseDetail2;

        LaborSituationDetail__c laboralSituation = new LaborSituationDetail__c(
            Name = 'Test LaboralSituation',
            Valoracion__c = val.Id,
            Active__c = true,
            Type__c = DocumentTypificationTriggerHelper.SICK_LEAVE_LABORAL_SITUATION_TYPE
        );
        insert laboralSituation;

        DocumentTypification__c doc = new DocumentTypification__c(
            Name = 'Test DocumentTypification',
            Account__c = acct.Id,
            Status__c = 'Pendiente de validar',
            Valoracion__c = val.Id,
            Type__c = 'DNI'
        );
        insert doc;

        INSSResolution__c inss = new INSSResolution__c(
            Name = 'INSS Resolution Test',
            Valoration__c = val.Id,
            LaborSituation__c = laboralSituation.Id,
            ResolutionType__c = 'Prórroga IT',
            NotificationDate__c = System.today()
        );
        insert inss;

        Case caseRecord = new Case(
            AccountId = acct.Id,
            Status = 'Pendiente resolver',
            Type = 'Incidencia Salesforce'
        );
        insert caseRecord;

        EmailMessage emailRecord = new EmailMessage(
            Subject = 'Test Subject',
            TextBody = 'Test Body',
            ParentId = caseRecord.Id
        );
        insert emailRecord;

        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('Test data for the file'),
            IsMajorVersion = true,
            Processed__c = false
        );
        insert contentVersion;

        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentVersion.Id
        ];

        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = doc.Id,
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        // insert contentDocumentLink;

        ContentVersion contentEmailVersion = new ContentVersion(
            Title = 'Test Email File',
            PathOnClient = 'TestEmailFile.pdf',
            VersionData = Blob.valueOf('Test data for the file related to an email'),
            IsMajorVersion = true,
            Processed__c = false
        );
        insert contentEmailVersion;

        ContentVersion insertedEmailContentVersion = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentEmailVersion.Id
        ];

        ContentDocumentLink contentEmailDocumentLink = new ContentDocumentLink(
            LinkedEntityId = emailRecord.Id,
            ContentDocumentId = insertedEmailContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentEmailDocumentLink;

        Contrario__c contrario = new Contrario__c(
            RecordTypeId = Schema.getGlobalDescribe().get('Contrario__c').getDescribe().getRecordTypeInfosByName().get('INSS').getRecordTypeId(),
            ContraryType__c = 'INSS',
            Name = 'Test Name'
        );
        insert contrario;

        Sentence__c sentence = new Sentence__c(
            Name = 'Sentence',
            Valoration__c = val.Id
        );
        insert sentence;

        Address__c address = new Address__c(
            Name = 'Test Address',
            RecordTypeId = Schema.getGlobalDescribe().get('Address__c').getDescribe().getRecordTypeInfosByName().get('Juzgados').getRecordTypeId()
        );
        insert address;

        CNO__c cno = new CNO__c(
            Name = 'Test CNO'
        );
        insert cno;

        Ocupaciones__c ocupacion = new 	Ocupaciones__c(
            CNO__c = cno.Id,
            Name = 'Test Ocupation'
        );
        insert ocupacion;
    }

    @isTest
    static void getRecordByIdTest(){

        List<Account> accounts = [SELECT Id, PersonEmail FROM Account WHERE PersonEmail = 'testemail@gmail.com' LIMIT 1];
        List<String> recordIds = new List<String> {accounts[0].Id};
        List<String> fields = new List<String> {'Id', 'Name', 'PersonEmail'};
        Test.startTest();
        List<sObject> result = ValMainDocumentTypificationController.getRecordById(recordIds, 'Account', fields);
        Test.stopTest();

        Assert.isFalse(result.isEmpty(), 'No records where found.');
    }

    @isTest
    static void getObjectTypeTest_Valoracion() {
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        String objType = ValMainDocumentTypificationController.getObjectType(val.Id);
        Test.stopTest();

        Assert.isTrue(objType == 'Valoracion', 'Object type is not Valoracion');
        Assert.isFalse(objType == 'Account', 'Object type is Account');
    }

    @isTest
    static void getObjectTypeTest_Account() {
        Account acct = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        String objType = ValMainDocumentTypificationController.getObjectType(acct.Id);
        Test.stopTest();

        Assert.isFalse(objType == 'Valoracion', 'Object type is not Valoracion');
        Assert.isTrue(objType == 'Account', 'Object type is Account');
    }

    @isTest
    static void getObjectTypeTest_KO() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        Test.startTest();
        String objType = ValMainDocumentTypificationController.getObjectType(opp.Id);
        Test.stopTest();

        Assert.isNull(objType, 'Object type is not null');
    }

    @isTest
    static void getAllPendingDocumentsTest() {
            
        List<Valoracion__c> valoraciones = [SELECT Id, Name, Opportunity__r.AccountId FROM Valoracion__c];
        List<DiseaseDetail__c> diseaseDetails = [SELECT Id, Name, Disease__r.Name, Valoracion__c FROM DiseaseDetail__c];
        List<LaborSituationDetail__c> laboralSituations = [SELECT Id, Name, Valoracion__c, Valoracion__r.Name FROM LaborSituationDetail__c];
        ContentVersion contentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<DocumentTypification__c> lstDocuments = [SELECT Id FROM DocumentTypification__c LIMIT 1];

        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentVersion.Id
        ];

        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = lstDocuments[0].Id,
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentDocumentLink;

        Test.startTest();
        List<ValMainDocumentTypificationController.ClientWrapper> clientWrappers = ValMainDocumentTypificationController.getAllPendingDocuments();
        Test.stopTest();

        Assert.isTrue(!clientWrappers.isEmpty(), 'ClientWrappers list is empty.');
    }
    

    @isTest
    static void getDocumentTypificationTypesTest() {
        Test.startTest();
        List<ValMainDocumentTypificationController.PicklistEntry> lstPicklistValues = ValMainDocumentTypificationController.getDocumentTypificationTypes();
        Test.stopTest();

        Assert.isTrue(!lstPicklistValues.isEmpty(), 'Picklist entries list is empty.');
    }

    @isTest
    static void getUsersTest() {
        User user = [SELECT Id FROM User LIMIT 1];

        Test.startTest();
        List<ValMainDocumentTypificationController.UserWrapper> lstUsers = ValMainDocumentTypificationController.getUsers();
        Test.stopTest();

        Assert.isTrue(!lstUsers.isEmpty(), 'Users list is empty.');
    }

    @isTest
    static void getFilteredDocumentsTest_Valoration() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValMainDocumentTypificationController.getFilteredDocuments(val.Id, 'Valoracion');
        Test.stopTest();
    }

    @isTest
    static void getFilteredDocumentsTest_Account() {

        Account acct = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        ValMainDocumentTypificationController.getFilteredDocuments(acct.Id, 'Account');
        Test.stopTest();
    }

    @isTest
    static void getFilteredDocumentsTest_Null() {

        Account acct = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        ValMainDocumentTypificationController.getFilteredDocuments(acct.Id, null);
        Test.stopTest();
    }

    @isTest
    static void createTypification_DNI() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'DNI';
        docInfo.validityDateDNI = '2024-01-01';
        docInfo.isEmailDoc = false;
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_MedicalReport() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Informe médico';
        docInfo.validityDateDNI = '2024-01-01';
        docInfo.isEmailDoc = true;
        docInfo.documentDate = '2024-01-01';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_IAECertificate() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Certificado IAE';
        docInfo.grupoIAE = 'Test group';
        docInfo.activityType = 'Test activity type';
        docInfo.entryDate = '2024-01-01';
        docInfo.validityDateDNI = '2024-01-01';
        docInfo.isEmailDoc = false;
        docInfo.documentDate = '2024-01-01';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_LaboralContract() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Contrato de trabajo';
        docInfo.collectiveBargaining = 'Test';
        docInfo.entryDate = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.documentDate = '2024-01-01';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_UnemploymentResolution() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Resolución Paro';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_SickLeaveReport() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Parte Baja';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.entryDate = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.documentDate = '2024-01-01';
        docInfo.diagnostic = 'test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;
        docInfo.probableRetirementDate = '2024-01-01';

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_IMS() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'IMS/dictamen';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_DissmisalLetter() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Carta de despido';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Disciplinario';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_Termination() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Finiquito';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_ParticularConditions() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Condiciones Particulares';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.dateEffect = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.policyNumber = '1000';
        docInfo.coveredContingencies = '12345';
        docInfo.insuranceType = 'Test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_GeneralConditions() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Condiciones Generales';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.dateEffect = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.policyNumber = '1000';
        docInfo.coveredContingencies = '12345';
        docInfo.insuranceType = 'Test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_HealthQuestionnaire() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Cuestionario de salud';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.policyNumber = '1000';
        docInfo.coveredContingencies = '12345';
        docInfo.insuranceType = 'Test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_InformeEmpleo() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Informe Demandante Empleo';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.situation = 'Alta';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.policyNumber = '1000';
        docInfo.coveredContingencies = '12345';
        docInfo.insuranceType = 'Test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_Disability() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Resolución discapacidad';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.dateEffect = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.situation = 'Alta';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.policyNumber = '1000';
        docInfo.coveredContingencies = '12345';
        docInfo.percentage = 10;
        docInfo.thirdPerson = true;
        docInfo.mobilityScale = 1;
        docInfo.insuranceType = 'Test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_Dependency() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Resolución dependencia';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.dateEffect = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.situation = 'Alta';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.policyNumber = '1000';
        docInfo.coveredContingencies = '12345';
        docInfo.percentage = 10;
        docInfo.thirdPerson = true;
        docInfo.mobilityScale = 1;
        docInfo.insuranceType = 'Test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_ProvidedServices() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Certificado Servicios Prestados';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.dateEffect = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.situation = 'Alta';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.policyNumber = '1000';
        docInfo.coveredContingencies = '12345';
        docInfo.percentage = 10;
        docInfo.thirdPerson = true;
        docInfo.mobilityScale = 1;
        docInfo.insuranceType = 'Test';
        docInfo.organization = 'Test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_Nomination() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];
        List<Ocupaciones__c> lstOcupation = [SELECT Id FROM Ocupaciones__c LIMIT 1];
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Nombramiento';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.dateEffect = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.situation = 'Alta';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.policyNumber = '1000';
        docInfo.coveredContingencies = '12345';
        docInfo.percentage = 10;
        docInfo.thirdPerson = true;
        docInfo.mobilityScale = 1;
        docInfo.insuranceType = 'Test';
        docInfo.profession = lstOcupation[0].Id;
        docInfo.appointmentDate = '2024-01-01';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_Payroll() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id]; 
        List<Ocupaciones__c> lstOcupation = [SELECT Id FROM Ocupaciones__c LIMIT 1]; 
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Nómina';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.dateEffect = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.situation = 'Alta';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.policyNumber = '1000';
        docInfo.coveredContingencies = '12345';
        docInfo.percentage = 10;
        docInfo.thirdPerson = true;
        docInfo.mobilityScale = 1;
        docInfo.insuranceType = 'Test';
        docInfo.profession = lstOcupation[0].Id;
        docInfo.appointmentDate = '2024-01-01';
        docInfo.ccBase = 1;
        docInfo.atBase = 1;
        docInfo.ultimaNomina = false;
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_DeathCertificate() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<Contrario__c> lstContrario = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];
        List<Ocupaciones__c> lstOcupation = [SELECT Id FROM Ocupaciones__c LIMIT 1];
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Certificado de defunción';
        docInfo.serviceEndDate = '2024-01-01';
        docInfo.regulatoryBase = 1000;
        docInfo.initialAmount = 1000;
        docInfo.entryDate = '2024-01-01';
        docInfo.dateEffect = '2024-01-01';
        docInfo.professionalCategory = 'Test Category';
        docInfo.company = lstContrario[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.laboralSituationId = lstLaboralSituation[0].Id;
        docInfo.documentDate = '2024-01-01';
        docInfo.situation = 'Alta';
        docInfo.diagnostic = 'Test';
        docInfo.courtDate = '2024-01-01';
        docInfo.conclusion = 'Test';
        docInfo.dismissalType = 'Test';
        docInfo.dismissalDate = '2024-01-01';
        docInfo.initialAmount = 1000;
        docInfo.description = 'Test';
        docInfo.policyNumber = '1000';
        docInfo.coveredContingencies = '12345';
        docInfo.percentage = 10;
        docInfo.thirdPerson = true;
        docInfo.mobilityScale = 1;
        docInfo.insuranceType = 'Test';
        docInfo.profession = lstOcupation[0].Id;
        docInfo.appointmentDate = '2024-01-01';
        docInfo.ccBase = 1;
        docInfo.atBase = 1;
        docInfo.ultimaNomina = false;
        docInfo.deceasedDate = '2024-01-01';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_FamilyBook() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Libro de familia';
        docInfo.documentDate = '2024-01-01';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;
        docInfo.isEmailDoc = false;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_LaboralLive() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Vida Laboral';
        docInfo.documentDate = '2024-01-01';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;
        docInfo.isEmailDoc = false;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_ContributionBases() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<LaborSituationDetail__c> lstLaboralSituation = [SELECT Id FROM LaborSituationDetail__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Bases de Cotización';
        docInfo.documentDate = '2024-01-01';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;
        docInfo.isEmailDoc = false;

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_INSSResolution() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        Contrario__c organ = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];
        List<INSSResolution__c> lstINSS = [SELECT Id FROM INSSResolution__c LIMIT 1];
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.valoracionId = val.Id;
        docInfo.inssResolutionId = lstINSS[0].Id;
        docInfo.type = 'Resolución INSS';
        docInfo.documentDate = '2024-01-01';
        docInfo.organId = organ.Id;
        docInfo.resolutionType = 'Prórroga IT';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.endDate = '2025-12-31';

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void createTypification_Sentence() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        List<Sentence__c> lstSentence = [SELECT Id FROM Sentence__c LIMIT 1];
        List<Address__c> lstAddress = [SELECT Id FROM Address__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.sentenceId = lstSentence[0].Id;
        docInfo.valoracionId = val.Id;
        docInfo.type = 'Sentencia';
        docInfo.sentenceNumber = '12345';
        docInfo.courtId = lstAddress[0].Id;
        docInfo.sentenceDecision = 'Estima';
        docInfo.ratioDecidendi = 'Test';
        docInfo.provenFact = 'Test';
        docInfo.ContentDocumentId = lstContentDocument[0].Id;
        docInfo.isEmailDoc = false;
        docInfo.documentDate = '2024-01-01';

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.createTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void getValidatedDocuments_Valoration() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        ContentVersion contentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<DocumentTypification__c> lstDocuments = [SELECT Id FROM DocumentTypification__c LIMIT 1];

        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentVersion.Id
        ];

        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = lstDocuments[0].Id,
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentDocumentLink;

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        doc.Status__c = 'Validado';
        update doc;

        Test.startTest();
        ValMainDocumentTypificationController.getValidatedDocuments(val.Id, 'Valoracion');
        Test.stopTest();
    }

    @isTest
    static void getValidatedDocuments_Account() {

        Account acct = [SELECT Id FROM Account LIMIT 1];

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        doc.Status__c = 'Validado';
        update doc;

        Test.startTest();
        ValMainDocumentTypificationController.getValidatedDocuments(acct.Id, 'Account');
        Test.stopTest();
    }

    @isTest
    static void getValidatedDocuments_KO() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        Test.startTest();
        ValMainDocumentTypificationController.getValidatedDocuments(opp.Id, null);
        Test.stopTest();
    }

    @isTest
    static void getRejectedDocuments_Valoration() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        doc.Status__c = 'Rechazado';
        update doc;

        Test.startTest();
        ValMainDocumentTypificationController.getRejectedDocuments(val.Id, 'Valoracion');
        Test.stopTest();
    }

    @isTest
    static void getRejectedDocuments_Account() {

        Account acct = [SELECT Id FROM Account LIMIT 1];

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        doc.Status__c = 'Rechazado';
        update doc;

        Test.startTest();
        ValMainDocumentTypificationController.getRejectedDocuments(acct.Id, 'Account');
        Test.stopTest();
    }

    @isTest
    static void getRejectedDocuments_KO() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        Test.startTest();
        ValMainDocumentTypificationController.getRejectedDocuments(opp.Id, null);
        Test.stopTest();
    }

    @isTest
    static void discardTypificationTest_IsEmailDoc() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        Contrario__c organ = [SELECT Id FROM Contrario__c LIMIT 1];
        List<ContentVersion> lstContentVersion = [SELECT Id FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'];
        List<ContentDocument> lstContentDocument = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :lstContentVersion[0].Id];  
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.rejectedReason = 'Documento no legible';
        docInfo.rejectedReasonDescription = 'Test description';
        docInfo.isEmailDoc = true;
        docInfo.contentDocumentId = lstContentDocument[0].Id;
        docInfo.type = 'DNI';

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.discardTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void discardTypificationTest_NoEmailDoc() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c];
        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        List<Account> acct = [SELECT Id, FirstName, LastName FROM Account];
        Contrario__c organ = [SELECT Id FROM Contrario__c LIMIT 1];
        
        ValMainDocumentTypificationController.DocInfo docInfo = new ValMainDocumentTypificationController.DocInfo();
        docInfo.docTypeId = doc.Id;
        docInfo.rejectedReason = 'Documento no legible';
        docInfo.rejectedReasonDescription = 'Test description';
        docInfo.isEmailDoc = false;
        docInfo.type = 'DNI';

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper();
        client.clientId = acct[0].Id;
        client.FirstName = acct[0].FirstName;
        client.LastName = acct[0].LastName;
        
        Test.startTest();
        Id id = ValMainDocumentTypificationController.discardTypification(JSON.serialize(client), JSON.serialize(docInfo));
        Test.stopTest();
    }

    @isTest
    static void getContrarioRecordTypesTest() {
        Test.startTest();
        List<ValMainDocumentTypificationController.RecordTypeWrapper> result = ValMainDocumentTypificationController.getContrarioRecordTypes();
        Test.stopTest();

        Assert.isFalse(result.isEmpty(), 'The contrarios record type list is empty.');
    }

    @isTest
    static void insertContrarioTest() {
        List<ValMainDocumentTypificationController.FieldWrapper> wrapper = new List<ValMainDocumentTypificationController.FieldWrapper>();
        ValMainDocumentTypificationController.FieldWrapper fieldWrapper = new ValMainDocumentTypificationController.FieldWrapper();
        fieldWrapper.apiName = 'Name';
        fieldWrapper.value = 'Test';
        fieldWrapper.required = true;
        fieldWrapper.type = 'text';
        wrapper.add(fieldWrapper);

        ValMainDocumentTypificationController.FieldWrapper fieldNumberWrapper = new ValMainDocumentTypificationController.FieldWrapper();
        fieldNumberWrapper.apiName = 'PostalCode__c';
        fieldNumberWrapper.value = '123';
        fieldNumberWrapper.required = false;
        fieldNumberWrapper.type = 'number';
        wrapper.add(fieldNumberWrapper);

        List<RecordType> RecordType = [SELECT Id FROM RecordType WHERE SobjectType = 'Contrario__c' LIMIT 1];
        
        Test.startTest();
        Id result = ValMainDocumentTypificationController.insertContrario(JSON.serialize(wrapper), RecordType[0].Id);
        Test.stopTest();

        Assert.isFalse(String.isBlank(result), 'No record was created');
    }


    @isTest
    static void getINSSResolution() {
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        List<ValMainDocumentTypificationController.PicklistEntry> wrapper = ValMainDocumentTypificationController.getINSSResolution(val.id);
        Test.stopTest();

        Assert.isFalse(wrapper.isEmpty(), 'The contrarios record type list is empty.');
    }

    @isTest
    static void sendInfoHerokuTest_Null() {

        DocumentTypification__c doc = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = DocumentTypificationTriggerHelper.DNI_DOCUMENT_TYPIFICATION;
        update doc;

        ValMainDocumentTypificationController.DocInfo docWrapper = new ValMainDocumentTypificationController.DocInfo();
        docWrapper.type = doc.Type__c;

        List<ValMainDocumentTypificationController.DocInfo> documentList = new List<ValMainDocumentTypificationController.DocInfo>();
        documentList.add(docWrapper);

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper('Test', documentList);

        Test.startTest();
        ValMainDocumentTypificationController.HerokuWrapper result = ValMainDocumentTypificationController.sendInfoHeroku(JSON.serialize(client), JSON.serialize(docWrapper));
        Test.stopTest();

        Assert.isNull(result, 'The method should return null.');
    }

    @isTest
    static void sendInfoHerokuTest_LaboralLive_Null() {

        DocumentTypification__c doc = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = DocumentTypificationTriggerHelper.LABORAL_LIVE_DOCUMENT_TYPIFICATION;
        update doc;

        Account acct = [SELECT Id FROM Account LIMIT 1];
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        DocumentTypification__c docInsert = new DocumentTypification__c(
            Name = 'Test DocumentTypification',
            Account__c = acct.Id,
            Status__c = 'Validado',
            Valoracion__c = val.Id,
            Type__c = DocumentTypificationTriggerHelper.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION
        );
        insert docInsert;

        ValMainDocumentTypificationController.DocInfo docWrapper = new ValMainDocumentTypificationController.DocInfo();
        docWrapper.type = doc.Type__c;

        List<ValMainDocumentTypificationController.DocInfo> documentList = new List<ValMainDocumentTypificationController.DocInfo>();
        documentList.add(docWrapper);

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper('Test', documentList);

        Test.startTest();
        ValMainDocumentTypificationController.HerokuWrapper result = ValMainDocumentTypificationController.sendInfoHeroku(JSON.serialize(client), JSON.serialize(docWrapper));
        Test.stopTest();

        Assert.isNull(result, 'The method should return null.');
    }

    @isTest
    static void sendInfoHerokuTest_LaboralLive() {

        DocumentTypification__c doc = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = DocumentTypificationTriggerHelper.LABORAL_LIVE_DOCUMENT_TYPIFICATION;
        update doc;

        Account acct = [SELECT Id FROM Account LIMIT 1];
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        DocumentTypification__c docInsert = new DocumentTypification__c(
            Name = 'Test DocumentTypification',
            Account__c = acct.Id,
            Status__c = 'Validado',
            Valoracion__c = val.Id,
            Type__c = DocumentTypificationTriggerHelper.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION
        );
        insert docInsert;

        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test Email File',
            PathOnClient = 'TestEmailFile.pdf',
            VersionData = Blob.valueOf('Test data for the file related to an email'),
            IsMajorVersion = true,
            Processed__c = false
        );
        insert contentVersion;

        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentVersion.Id
        ];

        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = docInsert.Id,
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentDocumentLink;

        ValMainDocumentTypificationController.DocInfo docWrapper = new ValMainDocumentTypificationController.DocInfo();
        docWrapper.type = doc.Type__c;
        docWrapper.valoracionId = val.Id;
        docWrapper.contentDocumentId = insertedContentVersion.ContentDocumentId;

        List<ValMainDocumentTypificationController.DocInfo> documentList = new List<ValMainDocumentTypificationController.DocInfo>();
        documentList.add(docWrapper);

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper('Test', documentList);

        Test.startTest();
        ValMainDocumentTypificationController.HerokuWrapper result = ValMainDocumentTypificationController.sendInfoHeroku(JSON.serialize(client), JSON.serialize(docWrapper));
        Test.stopTest();

        Assert.isNotNull(result, 'The method doesn\'t return any record.');
    }

    @isTest
    static void sendInfoHerokuTest_ContributionBases_Null() {

        DocumentTypification__c doc = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = DocumentTypificationTriggerHelper.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION;
        update doc;

        Account acct = [SELECT Id FROM Account LIMIT 1];
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        DocumentTypification__c docInsert = new DocumentTypification__c(
            Name = 'Test DocumentTypification',
            Account__c = acct.Id,
            Status__c = 'Validado',
            Valoracion__c = val.Id,
            Type__c = DocumentTypificationTriggerHelper.LABORAL_LIVE_DOCUMENT_TYPIFICATION
        );
        insert docInsert;

        ValMainDocumentTypificationController.DocInfo docWrapper = new ValMainDocumentTypificationController.DocInfo();
        docWrapper.type = doc.Type__c;

        List<ValMainDocumentTypificationController.DocInfo> documentList = new List<ValMainDocumentTypificationController.DocInfo>();
        documentList.add(docWrapper);

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper('Test', documentList);

        Test.startTest();
        ValMainDocumentTypificationController.HerokuWrapper result = ValMainDocumentTypificationController.sendInfoHeroku(JSON.serialize(client), JSON.serialize(docWrapper));
        Test.stopTest();

        Assert.isNull(result, 'The method should return null.');
    }

    @isTest
    static void sendInfoHerokuTest_ContributionBases() {

        DocumentTypification__c doc = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = DocumentTypificationTriggerHelper.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION;
        update doc;

        Account acct = [SELECT Id FROM Account LIMIT 1];
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        DocumentTypification__c docInsert = new DocumentTypification__c(
            Name = 'Test DocumentTypification',
            Account__c = acct.Id,
            Status__c = 'Validado',
            Valoracion__c = val.Id,
            Type__c = DocumentTypificationTriggerHelper.LABORAL_LIVE_DOCUMENT_TYPIFICATION
        );
        insert docInsert;

        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test Email File',
            PathOnClient = 'TestEmailFile.pdf',
            VersionData = Blob.valueOf('Test data for the file related to an email'),
            IsMajorVersion = true,
            Processed__c = false
        );
        insert contentVersion;

        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentVersion.Id
        ];

        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = docInsert.Id,
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentDocumentLink;

        ValMainDocumentTypificationController.DocInfo docWrapper = new ValMainDocumentTypificationController.DocInfo();
        docWrapper.type = doc.Type__c;
        docWrapper.valoracionId = val.Id;
        docWrapper.contentDocumentId = insertedContentVersion.ContentDocumentId;

        List<ValMainDocumentTypificationController.DocInfo> documentList = new List<ValMainDocumentTypificationController.DocInfo>();
        documentList.add(docWrapper);

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper('Test', documentList);

        Test.startTest();
        ValMainDocumentTypificationController.HerokuWrapper result = ValMainDocumentTypificationController.sendInfoHeroku(JSON.serialize(client), JSON.serialize(docWrapper));
        Test.stopTest();

        Assert.isNotNull(result, 'The method doesn\'t return any record.');
    }

    @isTest
    static void sendInfoHerokuTest_LeaveReport() {

        DocumentTypification__c doc = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = DocumentTypificationTriggerHelper.LEAVE_REPORT_DOCUMENT_TYPIFICATION;
        update doc;

        Account acct = [SELECT Id FROM Account LIMIT 1];
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        DocumentTypification__c docInsert = new DocumentTypification__c(
            Name = 'Test DocumentTypification',
            Account__c = acct.Id,
            Status__c = 'Validado',
            Valoracion__c = val.Id,
            Type__c = DocumentTypificationTriggerHelper.LABORAL_LIVE_DOCUMENT_TYPIFICATION
        );
        insert docInsert;

        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test Email File',
            PathOnClient = 'TestEmailFile.pdf',
            VersionData = Blob.valueOf('Test data for the file related to an email'),
            IsMajorVersion = true,
            Processed__c = false
        );
        insert contentVersion;

        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentVersion.Id
        ];

        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = docInsert.Id,
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentDocumentLink;

        DocumentTypification__c docInsert2 = new DocumentTypification__c(
            Name = 'Test DocumentTypification',
            Account__c = acct.Id,
            Status__c = 'Validado',
            Valoracion__c = val.Id,
            Type__c = DocumentTypificationTriggerHelper.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION
        );
        insert docInsert2;

        ContentVersion contentVersion2 = new ContentVersion(
            Title = 'Test Email File 2',
            PathOnClient = 'TestEmailFile2.pdf',
            VersionData = Blob.valueOf('Test data for the file related to an email'),
            IsMajorVersion = true,
            Processed__c = false
        );
        insert contentVersion2;

        ContentVersion insertedContentVersion2 = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentVersion2.Id
        ];

        ContentDocumentLink contentDocumentLink2 = new ContentDocumentLink(
            LinkedEntityId = docInsert2.Id,
            ContentDocumentId = insertedContentVersion2.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentDocumentLink2;

        ValMainDocumentTypificationController.DocInfo docWrapper = new ValMainDocumentTypificationController.DocInfo();
        docWrapper.type = doc.Type__c;
        docWrapper.valoracionId = val.Id;
        docWrapper.contentDocumentId = insertedContentVersion.ContentDocumentId;

        List<ValMainDocumentTypificationController.DocInfo> documentList = new List<ValMainDocumentTypificationController.DocInfo>();
        documentList.add(docWrapper);

        ValMainDocumentTypificationController.ClientWrapper client = new ValMainDocumentTypificationController.ClientWrapper('Test', documentList);

        Test.startTest();
        ValMainDocumentTypificationController.HerokuWrapper result = ValMainDocumentTypificationController.sendInfoHeroku(JSON.serialize(client), JSON.serialize(docWrapper));
        Test.stopTest();

        Assert.isNotNull(result, 'The method doesn\'t return any record.');
    }

    @isTest
    static void callHerokuWSTest_LaboralLive() {

        DocumentTypification__c doc = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = DocumentTypificationTriggerHelper.LABORAL_LIVE_DOCUMENT_TYPIFICATION;
        update doc;

        Account acct = [SELECT Id FROM Account LIMIT 1];
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        ValMainDocumentTypificationController.DocInfo docWrapper = new ValMainDocumentTypificationController.DocInfo();
        docWrapper.type = doc.Type__c;
        docWrapper.valoracionId = val.Id;

        List<ValMainDocumentTypificationController.DocInfo> documentList = new List<ValMainDocumentTypificationController.DocInfo>();
        documentList.add(docWrapper);

        ValMainDocumentTypificationController.HerokuWrapper herokuWrapper = new ValMainDocumentTypificationController.HerokuWrapper();
        herokuWrapper.urlVida = 'test';
        herokuWrapper.urlBases = 'test';

        Test.setMock(HttpCalloutMock.class, new MockCallout());

        Test.startTest();
        ValMainDocumentTypificationController.callHerokuWS(JSON.serialize(herokuWrapper), acct.Id, JSON.serialize(docWrapper));
        Test.stopTest();
    }

    @isTest
    static void callHerokuWSTest_LeaveReport() {

        DocumentTypification__c doc = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = DocumentTypificationTriggerHelper.LEAVE_REPORT_DOCUMENT_TYPIFICATION;
        update doc;

        Account acct = [SELECT Id FROM Account LIMIT 1];
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        ValMainDocumentTypificationController.DocInfo docWrapper = new ValMainDocumentTypificationController.DocInfo();
        docWrapper.type = doc.Type__c;
        docWrapper.valoracionId = val.Id;
        docWrapper.probableRetirementDate = '2024-01-01';

        List<ValMainDocumentTypificationController.DocInfo> documentList = new List<ValMainDocumentTypificationController.DocInfo>();
        documentList.add(docWrapper);

        ValMainDocumentTypificationController.HerokuWrapper herokuWrapper = new ValMainDocumentTypificationController.HerokuWrapper();
        herokuWrapper.urlVida = 'test';
        herokuWrapper.urlBases = 'test';

        Test.setMock(HttpCalloutMock.class, new MockCallout());

        Test.startTest();
        ValMainDocumentTypificationController.callHerokuWS(JSON.serialize(herokuWrapper), acct.Id, JSON.serialize(docWrapper));
        Test.stopTest();
    }

    @isTest
    static void callHerokuWSTest_UnemployementResolution() {

        DocumentTypification__c doc = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = DocumentTypificationTriggerHelper.UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION;
        update doc;

        Account acct = [SELECT Id FROM Account LIMIT 1];
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        ValMainDocumentTypificationController.DocInfo docWrapper = new ValMainDocumentTypificationController.DocInfo();
        docWrapper.type = doc.Type__c;
        docWrapper.valoracionId = val.Id;
        docWrapper.serviceEndDate = '2024-01-01';

        List<ValMainDocumentTypificationController.DocInfo> documentList = new List<ValMainDocumentTypificationController.DocInfo>();
        documentList.add(docWrapper);

        ValMainDocumentTypificationController.HerokuWrapper herokuWrapper = new ValMainDocumentTypificationController.HerokuWrapper();
        herokuWrapper.urlVida = 'test';
        herokuWrapper.urlBases = 'test';

        Test.setMock(HttpCalloutMock.class, new MockCallout());

        Test.startTest();
        ValMainDocumentTypificationController.callHerokuWS(JSON.serialize(herokuWrapper), acct.Id, JSON.serialize(docWrapper));
        Test.stopTest();
    }

    public class MockCallout implements HttpCalloutMock{
        public HttpResponse respond(HttpRequest req){
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type','application/json');
            res.setBody('{"nass":"test", "dni":"test", "fecha_efectos":"2024-01-01", "fecha_informe": "2024-01-01",'+
            ' "cumple_carencia_general": false, "cumple_carencia_especifica": false, "cumple_requisito_cotizacion": false}');
            res.setStatusCode(200);
            return res;
        }
    }
      @isTest
  static void getDocumentTypificationByContentDocumentTest() {
      // Arrange
      DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];
      doc.Status__c = 'Pendiente de validar';
      doc.DocumentDate__c = Date.valueOf('2025-08-18');
      doc.ReportType__c = 'Asistencial';
      doc.Specialty__c = 'Reumatología';
      doc.Description__c = 'Test description';
      doc.Plan__c = 'Test plan';
      update doc;

      ContentVersion contentVersion = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE PathOnClient = 'TestFile.pdf'
  LIMIT 1];

      ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
          LinkedEntityId = doc.Id,
          ContentDocumentId = contentVersion.ContentDocumentId,
          ShareType = 'V',
          Visibility = 'AllUsers'
      );
      insert contentDocumentLink;

      // Act
      Test.startTest();
      DocumentTypification__c result =
  ValMainDocumentTypificationController.getDocumentTypificationByContentDocument(contentVersion.ContentDocumentId);
      Test.stopTest();

      // Assert
      Assert.isNotNull(result, 'Should return a DocumentTypification record');
      Assert.areEqual(doc.Id, result.Id, 'Should return the correct DocumentTypification');
      Assert.areEqual(Date.valueOf('2025-08-18'), result.DocumentDate__c, 'Should include DocumentDate__c');
      Assert.areEqual('Asistencial', result.ReportType__c, 'Should include ReportType__c');
      Assert.areEqual('Reumatología', result.Specialty__c, 'Should include Specialty__c');
      Assert.areEqual('Test description', result.Description__c, 'Should include Description__c');
      Assert.areEqual('Test plan', result.Plan__c, 'Should include Plan__c');
  }

  @isTest
  static void getDocumentTypificationByContentDocumentTest_NoLinks() {
      // Arrange - ContentDocument sin links
      ContentVersion contentVersion = new ContentVersion(
          Title = 'Orphan File',
          PathOnClient = 'OrphanFile.pdf',
          VersionData = Blob.valueOf('Test orphan file'),
          IsMajorVersion = true
      );
      insert contentVersion;
      
      ContentVersion insertedCV = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id];
      
      // Act
      Test.startTest();
      DocumentTypification__c result = 
  ValMainDocumentTypificationController.getDocumentTypificationByContentDocument(insertedCV.ContentDocumentId);
      Test.stopTest();
      
      // Assert
      Assert.isNull(result, 'Should return null when no links exist');
  }

  @isTest
  static void getDocumentTypificationByContentDocumentTest_WrongEntityType() {
      // Arrange - ContentDocument linked to Account instead of DocumentTypification
      Account acct = [SELECT Id FROM Account LIMIT 1];
      
      ContentVersion contentVersion = new ContentVersion(
          Title = 'Account File',
          PathOnClient = 'AccountFile.pdf',
          VersionData = Blob.valueOf('Test account file'),
          IsMajorVersion = true
      );
      insert contentVersion;
      
      ContentVersion insertedCV = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id];
      
      ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
          LinkedEntityId = acct.Id,
          ContentDocumentId = insertedCV.ContentDocumentId,
          ShareType = 'V',
          Visibility = 'AllUsers'
      );
      insert contentDocumentLink;
      
      // Act
      Test.startTest();
      DocumentTypification__c result = 
  ValMainDocumentTypificationController.getDocumentTypificationByContentDocument(insertedCV.ContentDocumentId);
      Test.stopTest();
      
      // Assert
      Assert.isNull(result, 'Should return null when linked to wrong entity type');
  }

    @isTest
  static void findOrCreateCompanyTest_CreateNew() {
      String companyName = 'Nueva Empresa Test S.L.';
      
      Test.startTest();
      Id companyId = ValMainDocumentTypificationController.findOrCreateCompany(companyName);
      Test.stopTest();
      
      Assert.isNotNull(companyId, 'Should return a company ID');
      
      Contrario__c company = [SELECT Id, Name FROM Contrario__c WHERE Id = :companyId];
      Assert.areEqual(companyName, company.Name, 'Should create company with correct name');
  }

  @isTest
  static void findOrCreateCompanyTest_FindExisting() {
      // Crear empresa existente
      Id empresaRecordTypeId = Schema.SObjectType.Contrario__c
          .getRecordTypeInfosByName()
          .get('Empresa')
          .getRecordTypeId();

      Contrario__c existingCompany = new Contrario__c(
          Name = 'Empresa Existente S.A.',
          RecordTypeId = empresaRecordTypeId
      );
      insert existingCompany;

      Test.startTest();
      Id companyId = ValMainDocumentTypificationController.findOrCreateCompany('Empresa Existente');
      Test.stopTest();

      Assert.areEqual(existingCompany.Id, companyId, 'Should find existing company by similarity');
  }


  @isTest
  static void findOrCreateINSSTest_CreateNew() {
      String inssName = 'INSS de Test Province';

      Test.startTest();
      Id inssId = ValMainDocumentTypificationController.findOrCreateINSS(inssName);
      Test.stopTest();

      Assert.isNotNull(inssId, 'Should return an INSS ID');

      Contrario__c inss = [SELECT Id, Name FROM Contrario__c WHERE Id = :inssId];
      Assert.areEqual(inssName, inss.Name, 'Should create INSS with correct name');
  }

  @isTest
  static void findOrCreateINSSTest_FindExistingByProvince() {
      // Crear INSS existente
      Id inssRecordTypeId = Schema.SObjectType.Contrario__c
          .getRecordTypeInfosByName()
          .get('INSS')
          .getRecordTypeId();
          
      Contrario__c existingINSS = new Contrario__c(
          Name = 'INSS de Madrid',
          RecordTypeId = inssRecordTypeId
      );
      insert existingINSS;
      
      Test.startTest();
      Id inssId = ValMainDocumentTypificationController.findOrCreateINSS('INSS MADRID');
      Test.stopTest();
      
      Assert.areEqual(existingINSS.Id, inssId, 'Should find existing INSS by province matching');
  }

  @isTest
  static void findOrCreateINSSTest_BlankName() {
      Test.startTest();
      try {
          ValMainDocumentTypificationController.findOrCreateINSS('');
          Assert.fail('Should throw exception for blank name');
      } catch (IllegalArgumentException e) {
          Assert.isTrue(e.getMessage().contains('no puede estar vacío'), 'Should throw appropriate error');
      }
      Test.stopTest();
  }

  @isTest
  static void findOrCreateSentenceTest_CreateNew() {
      Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
      
      Map<String, Object> sentenceData = new Map<String, Object>{
          'sentenceNumber' => '999/2025',
          'courtName' => 'Juzgado Test',
          'sentenceDecision' => 'Estima',
          'ratioDecidendi' => 'Test ratio',
          'provenFact' => 'Test fact'
      };
      
      Test.startTest();
      Id sentenceId = ValMainDocumentTypificationController.findOrCreateSentence(sentenceData, val.Id);
      Test.stopTest();
      
      Assert.isNotNull(sentenceId, 'Should return a sentence ID');
      
      Sentence__c sentence = [
          SELECT SentenceNumber__c, Valoration__c, SentenceDecision__c, Court__c
          FROM Sentence__c 
          WHERE Id = :sentenceId
      ];
      
      Assert.areEqual('999/2025', sentence.SentenceNumber__c, 'Should create sentence with correct number');
      Assert.areEqual(val.Id, sentence.Valoration__c, 'Should link to correct valoration');
      Assert.areEqual('Estima', sentence.SentenceDecision__c, 'Should have correct decision');
      Assert.isNotNull(sentence.Court__c, 'Should have created court');
  }

  @isTest
  static void findOrCreateSentenceTest_UpdateExisting() {
      Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
      
      // Crear sentencia existente
      Sentence__c existingSentence = new Sentence__c(
          Name = '888/2025',
          SentenceNumber__c = '888/2025',
          Valoration__c = val.Id
      );
      insert existingSentence;
      
      Map<String, Object> sentenceData = new Map<String, Object>{
          'sentenceNumber' => '888/2025',
          'sentenceDecision' => 'Desestima'
      };
      
      Test.startTest();
      Id sentenceId = ValMainDocumentTypificationController.findOrCreateSentence(sentenceData, val.Id);
      Test.stopTest();
      
      Assert.areEqual(existingSentence.Id, sentenceId, 'Should return existing sentence ID');
      
      Sentence__c sentence = [SELECT SentenceDecision__c FROM Sentence__c WHERE Id = :sentenceId];
      Assert.areEqual('Desestima', sentence.SentenceDecision__c, 'Should update decision');
  }

  @isTest
  static void findOrCreateSentenceTest_BlankNumber() {
      Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
      
      Map<String, Object> sentenceData = new Map<String, Object>{
          'sentenceNumber' => ''
      };
      
      Test.startTest();
      try {
          ValMainDocumentTypificationController.findOrCreateSentence(sentenceData, val.Id);
          Assert.fail('Should throw exception for blank sentence number');
      } catch (IllegalArgumentException e) {
          Assert.isTrue(e.getMessage().contains('no puede estar vacío'), 'Should throw appropriate error');
      }
      Test.stopTest();
  }

  @isTest
  static void findOrCreateCourtTest_CreateNew() {
      String courtName = 'Juzgado de lo Social Número 99 de Test City';
      
      Test.startTest();
      Id courtId = ValMainDocumentTypificationController.findOrCreateCourt(courtName);
      Test.stopTest();
      
      Assert.isNotNull(courtId, 'Should return a court ID');
      
      Address__c court = [SELECT Id, Name FROM Address__c WHERE Id = :courtId];
      Assert.areEqual(courtName, court.Name, 'Should create court with correct name');
  }

    @isTest
  static void findOrCreateCourtTest_FindExisting() {
      // Crear tribunal existente
      Id juzgadosRecordTypeId = Schema.SObjectType.Address__c
          .getRecordTypeInfosByName()
          .get('Juzgados')
          .getRecordTypeId();

      Address__c existingCourt = new Address__c(
          Name = 'Juzgado de lo Social Número 5 de Valencia',
          RecordTypeId = juzgadosRecordTypeId
      );
      insert existingCourt;

      Test.startTest();
      // FIXED: Use search term that will actually match - 'Social' and 'Valencia' are in the name
      Id courtId = ValMainDocumentTypificationController.findOrCreateCourt('Social Número 5 de Valencia');
      Test.stopTest();

      Assert.areEqual(existingCourt.Id, courtId, 'Should find existing court by similarity');
  }


  @isTest
  static void findOrCreateCourtTest_BlankName() {
      Test.startTest();
      Id courtId = ValMainDocumentTypificationController.findOrCreateCourt('');
      Test.stopTest();

      Assert.isNull(courtId, 'Should return null for blank name');
  }

  @isTest
  static void getSentenceByIdTest() {
      Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
      Address__c court = [SELECT Id FROM Address__c LIMIT 1];

      Sentence__c sentence = new Sentence__c(
          Name = '777/2025',
          SentenceNumber__c = '777/2025',
          Valoration__c = val.Id,
          Court__c = court.Id,
          SentenceDecision__c = 'Estima Parcialmente',
          RatioDecidendi__c = 'Test ratio',
          ProvenFact__c = 'Test proven fact'
      );
      insert sentence;

      Test.startTest();
      Sentence__c result = ValMainDocumentTypificationController.getSentenceById(sentence.Id);
      Test.stopTest();

      Assert.isNotNull(result, 'Should return a sentence');
      Assert.areEqual('777/2025', result.SentenceNumber__c, 'Should have correct sentence number');
      Assert.areEqual('Estima Parcialmente', result.SentenceDecision__c, 'Should have correct decision');
      Assert.isNotNull(result.Court__r.Name, 'Should include court name');
  }

  @isTest
  static void getSentenceByIdTest_Null() {
      Test.startTest();
      Sentence__c result = ValMainDocumentTypificationController.getSentenceById(null);
      Test.stopTest();
      
      Assert.isNull(result, 'Should return null for null ID');
  }

  @isTest
  static void getSentencesTest_WithValoration() {
      Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
      
      // Crear varias sentencias para esta valoración
      List<Sentence__c> sentences = new List<Sentence__c>{
          new Sentence__c(
              Name = '111/2025',
              SentenceNumber__c = '111/2025',
              Valoration__c = val.Id
          ),
          new Sentence__c(
              Name = '222/2025',
              SentenceNumber__c = '222/2025',
              Valoration__c = val.Id
          )
      };
      insert sentences;
      
      Test.startTest();
      List<Map<String, String>> options = ValMainDocumentTypificationController.getSentences(val.Id);
      Test.stopTest();
      
      Assert.isTrue(options.size() >= 2, 'Should return at least 2 sentences');
  }

  @isTest
  static void getSentencesTest_NullValoration() {
      Test.startTest();
      List<Map<String, String>> options = ValMainDocumentTypificationController.getSentences(null);
      Test.stopTest();
      
      // Debería retornar lista vacía para valorationId null
      Assert.isNotNull(options, 'Should return empty list, not null');
  }

  @isTest
  static void getBuyerPersonaTest() {
      Valoracion__c val = [SELECT Id, BuyerPersona__c FROM Valoracion__c LIMIT 1];
      
      Test.startTest();
      String buyerPersona = ValMainDocumentTypificationController.getBuyerPersona(val.Id);
      Test.stopTest();
      
      Assert.areEqual(val.BuyerPersona__c, buyerPersona, 'Should return correct buyer persona');
  }



}