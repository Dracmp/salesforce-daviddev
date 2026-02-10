@isTest
public class documentPreviewTableControllerTest {

    @isTest
    static void testFetchDocuments() {
        Account acc = new Account(Name = 'Account A');
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Opp A',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10),
            AccountId = acc.Id
        );
        insert opp;

        Valoracion__c val = new Valoracion__c(
            Name = 'Val A',
            Opportunity__c = opp.Id
        );
        insert val;

        DocumentTypification__c doc = new DocumentTypification__c(
            Name = 'Doc A',
            Valoracion__c = val.Id,
            Type__c = 'Informe médico',
            Status__c = 'Pendiente de validar',
            DocumentDate__c = Date.today(),
            Account__c = acc.Id
        );
        insert doc;

        ContentVersion ver = new ContentVersion(
            Title = 'Doc A Title',
            PathOnClient = 'docA.pdf',
            VersionData = Blob.valueOf('Test'),
            IsMajorVersion = true
        );
        insert ver;

        ContentDocument cd = [
            SELECT Id FROM ContentDocument
            WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id = :ver.Id)
            LIMIT 1
        ];

        insert new ContentDocumentLink(
            LinkedEntityId = doc.Id,
            ContentDocumentId = cd.Id,
            ShareType = 'V'
        );

        Test.startTest();
        List<documentPreviewTableController.DocumentWrapper> results =
            documentPreviewTableController.fetchDocuments(val.Id, 'Valoracion__c');
        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals('Informe médico', results[0].type);
    }

    @isTest
    static void testFetchDocumentsInvalidId() {
        Test.startTest();
        try {
            documentPreviewTableController.fetchDocuments(null, null);
            System.assert(false, 'Should have thrown');
        } catch (Exception e) {
            System.assertEquals('Invalid Record Id', e.getMessage());
        }
        Test.stopTest();
    }
    
    @isTest
    static void testCaseRecordWithoutOpportunity() {
        Id fakeCaseRecordId = 'a05S80000000001AAA';
    
        Test.startTest();
        List<documentPreviewTableController.DocumentWrapper> results =
            documentPreviewTableController.fetchDocuments(fakeCaseRecordId, 'CaseRecord__c');
        Test.stopTest();
    
        System.assertEquals(0, results.size(), 'Expected no documents for fake CaseRecord__c without Opportunity');
    }

    @isTest
    static void testCaseWithoutAccount() {
        Case c = new Case(Subject = 'No Acc');
        insert c;

        Test.startTest();
        List<documentPreviewTableController.DocumentWrapper> results =
            documentPreviewTableController.fetchDocuments(c.Id, 'Case');
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Expected none');
    }

    @isTest
    static void testCaseWithOpportunityWithoutValoracion() {
        Account acc = new Account(Name = 'No Val Acc');
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'No Val Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(5),
            AccountId = acc.Id
        );
        insert opp;

        Case c = new Case(Subject = 'Case with Opp but no Val', AccountId = acc.Id);
        insert c;

        Test.startTest();
        List<documentPreviewTableController.DocumentWrapper> results =
            documentPreviewTableController.fetchDocuments(c.Id, 'Case');
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Expected none');
    }

    @isTest
    static void testCaseWithValoracionDocument() {
        MetadataTriggerHandler.bypass('Account');

        Account acc = new Account(Name = 'CaseVal Acc');
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Opp for Case',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10),
            AccountId = acc.Id
        );
        insert opp;

        Valoracion__c val = new Valoracion__c(
            Name = 'Val with Doc',
            Opportunity__c = opp.Id
        );
        insert val;

        Case c = new Case(Subject = 'Case with docs', AccountId = acc.Id);
        insert c;

        DocumentTypification__c doc = new DocumentTypification__c(
            Name = 'Rejected Doc',
            Valoracion__c = val.Id,
            Type__c = 'Informe médico',
            Status__c = 'Rechazado',
            RejectedReason__c = 'Documento caducado',
            DocumentDate__c = Date.today(),
            Account__c = acc.Id
        );
        insert doc;

        ContentVersion ver = new ContentVersion(
            Title = 'RejectedDoc',
            PathOnClient = 'doc.pdf',
            VersionData = Blob.valueOf('123'),
            IsMajorVersion = true
        );
        insert ver;

        ContentDocument cd = [
            SELECT Id FROM ContentDocument
            WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id = :ver.Id)
            LIMIT 1
        ];

        insert new ContentDocumentLink(
            LinkedEntityId = doc.Id,
            ContentDocumentId = cd.Id,
            ShareType = 'V'
        );

        Test.startTest();
        List<documentPreviewTableController.DocumentWrapper> results =
            documentPreviewTableController.fetchDocuments(c.Id, 'Case');
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Expected doc from Case');
        System.assertEquals('Rechazado', results[0].status);
        System.assertEquals('Documento caducado', results[0].rejectedReason);

        MetadataTriggerHandler.clearBypass('Account');
    }
    @isTest
static void testCaseWithoutOpportunities() {
    // Case with an Account, but no Opportunities related
    Account acc = new Account(Name = 'Account Without Opportunities');
    insert acc;

    Case c = new Case(Subject = 'Test Case', AccountId = acc.Id);
    insert c;

    Test.startTest();
    List<documentPreviewTableController.DocumentWrapper> results =
        documentPreviewTableController.fetchDocuments(c.Id, 'Case');
    Test.stopTest();

    System.assertEquals(0, results.size(), 'Expected no documents because no related Opportunities exist');
}

@isTest
static void testCaseWithOpportunitiesNoValoraciones() {
    // Create Account and Opportunity
    Account acc = new Account(Name = 'Account Without Valoraciones');
    insert acc;

    Opportunity opp = new Opportunity(
        Name = 'Opp Without Valoracion',
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        AccountId = acc.Id
    );
    insert opp;

    Case c = new Case(Subject = 'Case linked to Opportunity with no Valoracion', AccountId = acc.Id);
    insert c;

    Test.startTest();
    List<documentPreviewTableController.DocumentWrapper> results =
        documentPreviewTableController.fetchDocuments(c.Id, 'Case');
    Test.stopTest();

    System.assertEquals(0, results.size(), 'Expected no documents because no Valoracion is linked to Opportunity');
}

@isTest
static void testValoracionDocumentWithoutContentLink() {
    // Setup Account, Opportunity, Valoracion
    Account acc = new Account(Name = 'Acc with no Content Link');
    insert acc;

    Opportunity opp = new Opportunity(
        Name = 'Opp',
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        AccountId = acc.Id
    );
    insert opp;

    Valoracion__c val = new Valoracion__c(Name = 'Val', Opportunity__c = opp.Id);
    insert val;

    // Create document without ContentDocumentLink
    DocumentTypification__c doc = new DocumentTypification__c(
        Name = 'Doc without Content Link',
        Valoracion__c = val.Id,
        Type__c = 'Informe médico',
        Status__c = 'Validado',
        DocumentDate__c = Date.today(),
        Account__c = acc.Id
    );
    insert doc;

    Test.startTest();
    List<documentPreviewTableController.DocumentWrapper> results =
        documentPreviewTableController.fetchDocuments(val.Id, 'Valoracion__c');
    Test.stopTest();

    System.assertEquals(0, results.size(), 'Expected no documents because no ContentDocumentLink is present');
}
@isTest
static void testUnknownObjectApiNameReturnsEmpty() {
    Id dummyId = '001000000000001'; // Random valid 15-char ID (e.g., Account)

    Test.startTest();
    List<documentPreviewTableController.DocumentWrapper> results =
        documentPreviewTableController.fetchDocuments(dummyId, 'UnrelatedObject__c');
    Test.stopTest();

    System.assertEquals(0, results.size(), 'Expected empty list for unknown objectApiName');
}
@isTest
static void testGetDocumentsFromValoracionesWithEmptyList() {
    // Use reflection-style testing to directly call private method if allowed
    // Otherwise: simulate through Case/CaseRecord pointing to empty Valoracion set

    // Create Account + Opportunity
    Account acc = new Account(Name = 'No Docs');
    insert acc;

    Opportunity opp = new Opportunity(
        Name = 'No Docs Opp',
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(5),
        AccountId = acc.Id
    );
    insert opp;

    // Case without Valoracion
    Case c = new Case(Subject = 'Case', AccountId = acc.Id);
    insert c;

    // Confirm it returns empty
    Test.startTest();
    List<documentPreviewTableController.DocumentWrapper> results =
        documentPreviewTableController.fetchDocuments(c.Id, 'Case');
    Test.stopTest();

    System.assertEquals(0, results.size(), 'Expected empty list due to no Valoracion');
}

@isTest
static void testEscritoDocumentDirectlyLinkedToCaseRecord() {
    // Initialize Counter Custom Setting
    Counter_del2__c counter = new Counter_del2__c();
    counter.SS__c = 1;
    counter.LA__c = 1;
    counter.CI__c = 1;
    counter.CO__c = 1;
    counter.CP__c = 1;
    counter.JUB__c = 1;
    counter.RO__c = 1;
    counter.COMPA__c = 1;
    counter.Archivo__c = 1;
    insert counter;

    // Test the new functionality for Escrito documents linked to CaseRecord__c
    // Create PersonAccount
    Account acc = new Account(
        FirstName = 'Escrito',
        LastName = 'Test Account',
        RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
    );
    insert acc;

    Opportunity opp = new Opportunity(
        Name = 'Escrito Test Opp',
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        AccountId = acc.Id
    );
    insert opp;

    CaseRecord__c caseRecord = new CaseRecord__c(
        Opportunity__c = opp.Id,
        Cliente__c = acc.Id
    );
    insert caseRecord;

    // Create an Escrito document linked directly to CaseRecord__c
    DocumentTypification__c escritoDoc = new DocumentTypification__c(
        Name = 'Escrito de Demanda',
        CaseRecord__c = caseRecord.Id,
        Type__c = 'Escrito',
        Status__c = 'Validado',
        DocumentDate__c = Date.today(),
        GoogleDocUrl__c = 'https://docs.google.com/document/d/test123',
        Account__c = acc.Id
    );
    insert escritoDoc;

    Test.startTest();
    List<documentPreviewTableController.DocumentWrapper> results =
        documentPreviewTableController.fetchDocuments(caseRecord.Id, 'CaseRecord__c');
    Test.stopTest();

    System.assertEquals(1, results.size(), 'Expected 1 Escrito document');
    System.assertEquals('Escrito', results[0].type, 'Document type should be Escrito');
    System.assertEquals('Escrito de Demanda', results[0].name, 'Document name should match');
    System.assertEquals('https://docs.google.com/document/d/test123', results[0].googleDocUrl, 'GoogleDocUrl should match');
    System.assertEquals(null, results[0].contentDocumentId, 'ContentDocumentId should be null for Escrito documents');
}

@isTest
static void testCaseRecordWithEscritoAndValoracionDocuments() {
    // Initialize Counter Custom Setting
    Counter_del2__c counter = new Counter_del2__c();
    counter.SS__c = 1;
    counter.LA__c = 1;
    counter.CI__c = 1;
    counter.CO__c = 1;
    counter.CP__c = 1;
    counter.JUB__c = 1;
    counter.RO__c = 1;
    counter.COMPA__c = 1;
    counter.Archivo__c = 1;
    insert counter;

    // Test that both Escrito documents and Valoracion documents are returned
    // Create PersonAccount
    Account acc = new Account(
        FirstName = 'Mixed',
        LastName = 'Docs Account',
        RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
    );
    insert acc;

    Opportunity opp = new Opportunity(
        Name = 'Mixed Docs Opp',
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        AccountId = acc.Id
    );
    insert opp;

    CaseRecord__c caseRecord = new CaseRecord__c(
        Opportunity__c = opp.Id,
        Cliente__c = acc.Id
    );
    insert caseRecord;

    Valoracion__c val = new Valoracion__c(
        Name = 'Test Valoracion',
        Opportunity__c = opp.Id
    );
    insert val;

    // Create Escrito document
    DocumentTypification__c escritoDoc = new DocumentTypification__c(
        Name = 'Escrito Test',
        CaseRecord__c = caseRecord.Id,
        Type__c = 'Escrito',
        Status__c = 'Validado',
        DocumentDate__c = Date.today(),
        GoogleDocUrl__c = 'https://docs.google.com/document/d/escrito',
        Account__c = acc.Id
    );
    insert escritoDoc;

    // Create Informe médico document
    DocumentTypification__c informeDoc = new DocumentTypification__c(
        Name = 'Informe Test',
        Valoracion__c = val.Id,
        Type__c = 'Informe médico',
        Status__c = 'Pendiente de validar',
        DocumentDate__c = Date.today(),
        Account__c = acc.Id
    );
    insert informeDoc;

    // Add ContentDocumentLink for Informe
    ContentVersion ver = new ContentVersion(
        Title = 'Informe PDF',
        PathOnClient = 'informe.pdf',
        VersionData = Blob.valueOf('Test Content'),
        IsMajorVersion = true
    );
    insert ver;

    ContentDocument cd = [
        SELECT Id FROM ContentDocument
        WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id = :ver.Id)
        LIMIT 1
    ];

    insert new ContentDocumentLink(
        LinkedEntityId = informeDoc.Id,
        ContentDocumentId = cd.Id,
        ShareType = 'V'
    );

    Test.startTest();
    List<documentPreviewTableController.DocumentWrapper> results =
        documentPreviewTableController.fetchDocuments(caseRecord.Id, 'CaseRecord__c');
    Test.stopTest();

    System.assertEquals(2, results.size(), 'Expected 2 documents (Escrito + Informe)');

    // Find Escrito document in results
    documentPreviewTableController.DocumentWrapper escritoResult = null;
    documentPreviewTableController.DocumentWrapper informeResult = null;

    for (documentPreviewTableController.DocumentWrapper doc : results) {
        if (doc.type == 'Escrito') {
            escritoResult = doc;
        } else if (doc.type == 'Informe médico') {
            informeResult = doc;
        }
    }

    System.assertNotEquals(null, escritoResult, 'Escrito document should be in results');
    System.assertNotEquals(null, informeResult, 'Informe document should be in results');
    System.assertEquals('https://docs.google.com/document/d/escrito', escritoResult.googleDocUrl, 'Escrito should have GoogleDocUrl');
    System.assertNotEquals(null, informeResult.contentDocumentId, 'Informe should have ContentDocumentId');
}

@isTest
static void testEscritoDocumentWithoutGoogleDocUrl() {
    // Initialize Counter Custom Setting
    Counter_del2__c counter = new Counter_del2__c();
    counter.SS__c = 1;
    counter.LA__c = 1;
    counter.CI__c = 1;
    counter.CO__c = 1;
    counter.CP__c = 1;
    counter.JUB__c = 1;
    counter.RO__c = 1;
    counter.COMPA__c = 1;
    counter.Archivo__c = 1;
    insert counter;

    // Test that Escrito documents without GoogleDocUrl are not returned
    // Create PersonAccount
    Account acc = new Account(
        FirstName = 'No URL',
        LastName = 'Account',
        RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
    );
    insert acc;

    Opportunity opp = new Opportunity(
        Name = 'No URL Opp',
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        AccountId = acc.Id
    );
    insert opp;

    CaseRecord__c caseRecord = new CaseRecord__c(
        Opportunity__c = opp.Id,
        Cliente__c = acc.Id
    );
    insert caseRecord;

    // Create Escrito without GoogleDocUrl
    DocumentTypification__c escritoDoc = new DocumentTypification__c(
        Name = 'Escrito Without URL',
        CaseRecord__c = caseRecord.Id,
        Type__c = 'Escrito',
        Status__c = 'Validado',
        DocumentDate__c = Date.today(),
        Account__c = acc.Id
    );
    insert escritoDoc;

    Test.startTest();
    List<documentPreviewTableController.DocumentWrapper> results =
        documentPreviewTableController.fetchDocuments(caseRecord.Id, 'CaseRecord__c');
    Test.stopTest();

    System.assertEquals(0, results.size(), 'Expected no documents because Escrito has no GoogleDocUrl');
}
}