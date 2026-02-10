@isTest
private class ValAttachmentCardControllerTest {

private static Account createAccountAndContact(String provinceCode) {
    Account acc = new Account(Name = 'Cuenta Test');
    insert acc;

    Contact c = new Contact(FirstName = 'Ana', LastName = 'Test', AccountId = acc.Id);
    if (provinceCode != null) {
        c.put('Province__c', provinceCode); // ✅ safely set the Contact field
    }
    insert c;

    return acc;
}

    private static Account createAccountAndContact() {
        return createAccountAndContact(null); // ✅ fallback for all existing tests
    }


    private static Opportunity createOpportunity(Id accId) {
        Opportunity opp = new Opportunity(
            Name = 'Oportunidad Test',
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            AccountId = accId
        );
        insert opp;
        return opp;
    }

    private static Valoracion__c createValoracion(Id oppId) {
        Valoracion__c val = new Valoracion__c(
            Opportunity__c = oppId,
            BuyerPersona__c = 'persona_1',
            Intention__c = 'IPA'
        );
        insert val;
        return val;
    }

    private static Disease__c createDisease() {
        Disease__c dis = new Disease__c(Name = 'Test Enfermedad');
        insert dis;
        return dis;
    }

    private static DiseaseDetail__c createDiseaseDetail(Id valId, Id disId) {
        DiseaseDetail__c dd = new DiseaseDetail__c(
            Name = 'Dolor lumbar',
            Valoracion__c = valId,
            Disease__c = disId
        );
        insert dd;
        return dd;
    }

    @isTest static void testSendDocumentAttachment() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);

        ValAttachmentFile result = ValAttachmentCardController.sendDocumentAttachment(
            'test.pdf',
            EncodingUtil.base64Encode(Blob.valueOf('Contenido test')),
            JSON.serialize(new ValAttachmentFile()),
            val.Id,
            'DNI'
        );

        System.assertNotEquals(null, result);
    }

    @isTest static void testSendMultipleDocumentAttachment() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);

        ValAttachmentCardHelper.DocumentTypification file = new ValAttachmentCardHelper.DocumentTypification();
        file.fileName = 'doc1.pdf';
        file.fileContent = EncodingUtil.base64Encode(Blob.valueOf('Archivo 1'));
        file.category = 'juridico';

        List<ValAttachmentCardHelper.DocumentTypification> files = new List<ValAttachmentCardHelper.DocumentTypification>{ file };

        List<ValAttachmentFile> result = ValAttachmentCardController.sendMultipleDocumentAttachment(
            JSON.serialize(files),
            val.Id,
            'Bases de Cotización'
        );

        System.assert(result.size() > 0);
    }

    @isTest static void testGetDocumentTypification() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);

        List<ValAttachmentFile> result = ValAttachmentCardController.getDocumentTypification(
            val.Id,
            'DNI'
        );

        System.assertNotEquals(null, result);
    }

    @isTest static void testSendDiseaseDocumentAttachment() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);
        Disease__c dis = createDisease();
        DiseaseDetail__c dd = createDiseaseDetail(val.Id, dis.Id);

        ValAttachmentFile result = ValAttachmentCardController.sendDiseaseDocumentAttachment(
            'enfermedad.pdf',
            EncodingUtil.base64Encode(Blob.valueOf('informe')),
            JSON.serialize(new ValAttachmentFile()),
            val.Id,
            'Informe médico',
            dd.Id
        );

        System.assertNotEquals(null, result);
    }

    @isTest static void testGetAllDiseaseDocuments() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);
        Disease__c dis = createDisease();
        DiseaseDetail__c dd = createDiseaseDetail(val.Id, dis.Id);

        List<ValAttachmentFile> result = ValAttachmentCardController.getAllDiseaseDocuments(val.Id);

        System.assertNotEquals(null, result);
    }

@isTest static void testGetAllDiseaseDocuments_ValidDocument() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);
    Disease__c dis = createDisease();
    DiseaseDetail__c dd = createDiseaseDetail(val.Id, dis.Id);

    DocumentTypification__c doc = new DocumentTypification__c(
        DiseaseDetail__c = dd.Id,
        Type__c = 'Informe médico',
        Status__c = 'Pendiente de validar',
        Account__c = acc.Id
    );
    insert doc;

    Test.startTest();
    List<ValAttachmentFile> result = ValAttachmentCardController.getAllDiseaseDocuments(val.Id);
    Test.stopTest();

    System.assert(result.size() > 0, 'Expected at least one document to be returned');
    System.assertEquals(true, result[0].fileInValidation);
}


@isTest static void testCreateMultipleDocumentsTypification_WithAndWithoutDisease() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);
    Disease__c dis = createDisease();
    DiseaseDetail__c dd = createDiseaseDetail(val.Id, dis.Id);

    ValAttachmentCardHelper.DocumentTypification doc1 = new ValAttachmentCardHelper.DocumentTypification();
    doc1.fileName = 'doc1.pdf';
    doc1.fileContent = EncodingUtil.base64Encode(Blob.valueOf('Archivo 1'));
    doc1.diseaseDetailId = dd.Id;
    doc1.category = 'medico';

    ValAttachmentCardHelper.DocumentTypification doc2 = new ValAttachmentCardHelper.DocumentTypification();
    doc2.fileName = 'doc2.pdf';
    doc2.fileContent = EncodingUtil.base64Encode(Blob.valueOf('Archivo 2'));
    doc2.category = 'juridico';

    List<ValAttachmentCardHelper.DocumentTypification> files = new List<ValAttachmentCardHelper.DocumentTypification>{ doc1, doc2 };

    Test.startTest();
    List<ValAttachmentFile> result = ValAttachmentCardController.sendMultipleDocumentAttachment(
        JSON.serialize(files),
        val.Id,
        'DNI'
    );
    Test.stopTest();

    System.assertEquals(2, result.size());
}

@isTest static void testGetDocumentTypification_NoDocuments() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);

    Test.startTest();
    List<ValAttachmentFile> result = ValAttachmentCardController.getDocumentTypification(
        val.Id,
        'DNI' // no documents inserted
    );
    Test.stopTest();

    System.assertEquals(1, result.size());
    System.assertEquals(true, result[0].fileNew);
}

@isTest static void testGetAllDiseaseDocuments_MultipleDocsSameDisease() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);
    Disease__c dis = createDisease();
    DiseaseDetail__c dd = createDiseaseDetail(val.Id, dis.Id);

    List<DocumentTypification__c> docs = new List<DocumentTypification__c>{
        new DocumentTypification__c(
            DiseaseDetail__c = dd.Id,
            Type__c = 'Informe médico',
            Status__c = 'Validado',
            Account__c = acc.Id
        ),
        new DocumentTypification__c(
            DiseaseDetail__c = dd.Id,
            Type__c = 'Informe médico',
            Status__c = 'Pendiente de validar',
            Account__c = acc.Id
        )
    };
    insert docs;

    Test.startTest();
    List<ValAttachmentFile> result = ValAttachmentCardController.getAllDiseaseDocuments(val.Id);
    Test.stopTest();

    System.assertEquals(2, result.size());
}

@isTest static void testGetDocumentTypification_EmptyResult() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);

    Test.startTest();
    List<ValAttachmentFile> result = ValAttachmentCardController.getDocumentTypification(val.Id, 'DNI');
    Test.stopTest();

    System.assertEquals(1, result.size());
    System.assertEquals(true, result[0].fileNew);
    System.assertEquals('DNI', result[0].name);
}

    @isTest static void testGetDocumentTypification_ICAMS_NonCatalunya() {
        Account acc = createAccountAndContact('28'); // Madrid

        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);

        DocumentTypification__c doc = new DocumentTypification__c(
            Valoracion__c = val.Id,
            Type__c = 'Informe síntesis / Dictamen ICAMS (CAT)',
            Status__c = ValDocumentsHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION,
            Account__c = acc.Id
        );
        insert doc;

        Test.startTest();
        List<ValAttachmentFile> result = ValAttachmentCardController.getDocumentTypification(val.Id, 'Informe síntesis / Dictamen ICAMS (CAT)');
        Test.stopTest();

        System.assertEquals(true, result[0].fileInValidation);
    }


@isTest
static void testGetAttachmentsFiles_NoContentLinks() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);

    DocumentTypification__c doc = new DocumentTypification__c(
        Valoracion__c = val.Id,
        Type__c = 'DNI',
        Status__c = ValDocumentsHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION,
        Account__c = acc.Id
    );
    insert doc;

    ValAttachmentFile file = new ValAttachmentFile();
    file.documentTypificationId = doc.Id;

    Map<Id, String> docMap = new Map<Id, String>{
        doc.Id => 'DNI'
    };

    List<ValAttachmentFile> files = new List<ValAttachmentFile>{ file };

    Test.startTest();
    List<ValAttachmentFile> result = ValAttachmentCardHelper.getAttachmentsFiles(docMap, files);
    Test.stopTest();

    System.assertEquals(1, result.size(), 'Should return one file');
    System.assertEquals(doc.Id, result[0].documentTypificationId);
    System.assert(String.isBlank(result[0].contentDocumentId), 'No ContentDocument should be linked');
}

@isTest static void testGetDocumentTypification_ICAMS_NoValoracion() {
    List<ValAttachmentFile> result;

    Test.startTest();
    result = ValAttachmentCardController.getDocumentTypification(
        'a1Z000000000001AAA', // Fake recordId not linked to any Valoracion__c
        'Informe síntesis / Dictamen ICAMS (CAT)'
    );
    Test.stopTest();

    System.assertNotEquals(null, result);
}

@isTest static void testGetDocumentTypification_ValidatedDocument() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);

    DocumentTypification__c doc = new DocumentTypification__c(
        Valoracion__c = val.Id,
        Type__c = 'DNI',
        Status__c = 'Validado',
        Account__c = acc.Id
    );
    insert doc;

    Test.startTest();
    List<ValAttachmentFile> result = ValAttachmentCardController.getDocumentTypification(val.Id, 'DNI');
    Test.stopTest();

    System.assertEquals(true, result[0].fileValidated);
}

@isTest static void testGetAllDiseaseDocuments_NoDiseases() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);

    Test.startTest();
    List<ValAttachmentFile> result = ValAttachmentCardController.getAllDiseaseDocuments(val.Id);
    Test.stopTest();

    System.assertEquals(0, result.size());
}

@isTest static void testGetAttachmentsFiles_PartialMatch() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);

    // Create 2 document records
    DocumentTypification__c doc1 = new DocumentTypification__c(
        Valoracion__c = val.Id,
        Type__c = 'DNI',
        Status__c = 'Validado',
        Account__c = acc.Id
    );
    DocumentTypification__c doc2 = new DocumentTypification__c(
        Valoracion__c = val.Id,
        Type__c = 'DNI',
        Status__c = 'Validado',
        Account__c = acc.Id
    );
    insert new List<DocumentTypification__c>{ doc1, doc2 };

    // Manually link only one to a ContentDocument
    // (you’d simulate or insert a fake ContentDocumentLink to only one)

    // Then call `getDocumentTypification` and assert:
    // - One has `fileAttachmentName` and `contentDocumentId`
    // - One has null
}

@isTest static void testGetAllDiseaseDocuments_MultipleValid() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);
    Disease__c dis = createDisease();
    DiseaseDetail__c dd = createDiseaseDetail(val.Id, dis.Id);

    // Insert two valid documents for same disease
    insert new List<DocumentTypification__c>{
        new DocumentTypification__c(
            DiseaseDetail__c = dd.Id,
            Type__c = 'Informe médico',
            Status__c = 'Validado',
            Account__c = acc.Id
        ),
        new DocumentTypification__c(
            DiseaseDetail__c = dd.Id,
            Type__c = 'Informe médico',
            Status__c = 'Validado',
            Account__c = acc.Id
        )
    };

    Test.startTest();
    List<ValAttachmentFile> result = ValAttachmentCardController.getAllDiseaseDocuments(val.Id);
    Test.stopTest();

    System.assertEquals(2, result.size());
    System.assert(result[0].fileValidated);
}

@isTest static void testCreateMultipleDocumentsTypification_OnlyCategorySet() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);
    Valoracion__c val = createValoracion(opp.Id);

    ValAttachmentCardHelper.DocumentTypification file = new ValAttachmentCardHelper.DocumentTypification();
    file.fileName = 'doc3.pdf';
    file.fileContent = EncodingUtil.base64Encode(Blob.valueOf('Contenido'));
    file.category = 'juridico'; // no diseaseDetailId

    List<ValAttachmentCardHelper.DocumentTypification> files = new List<ValAttachmentCardHelper.DocumentTypification>{ file };

    Test.startTest();
    List<ValAttachmentFile> result = ValAttachmentCardController.sendMultipleDocumentAttachment(
        JSON.serialize(files),
        val.Id,
        'DNI'
    );
    Test.stopTest();

    System.assertEquals(1, result.size());
}

}