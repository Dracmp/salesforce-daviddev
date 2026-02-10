@IsTest
private class ValDocumentsBuyerMauricioTest {

    @TestSetup
    static void makeData(){
        
        Account acct = new Account(
            FirstName = 'Account',
            LastName = 'Test',
            PersonBirthdate = System.today() + 1,
            PersonEmail = 'testemail@gmail.com',
            Phone = '653134565',
            DNI__pc = '12345678F',
            ComunidadAutonoma__pc = '04'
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
            Type__c = 'Nómina',
            LastPayroll__c = true
        );
        insert doc;

        INSSResolution__c inss = new INSSResolution__c(
            Name = 'INSS Resolution Test',
            Valoration__c = val.Id,
            LaborSituation__c = laboralSituation.Id
        );
        insert inss;

        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('Test data for the file'),
            IsMajorVersion = true
        );
        insert contentVersion;

        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentVersion.Id
        ];
    
        // Use the ContentDocumentId to insert ContentDocumentLink
        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = acct.Id,
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentDocumentLink;
    }

    @isTest
    static void getValoracionAccidentDateTest() {

        List<Valoracion__c> lstVals = [SELECT AccidentDate__c FROM Valoracion__c LIMIT 1];
        
        Test.startTest();
        Valoracion__c result = ValDocumentsBuyerMauricioController.getValoracionAccidentDate(lstVals[0].Id);
        Test.stopTest();
    }

    @isTest
    static void getAccountNameTest() {
        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        String result = ValDocumentsBuyerMauricioController.getAccountName(lstValorations[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The method should return a string.');
    }

    @isTest
    static void getBlock1AttachmentsTest_LastPayroll() {

        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c];

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = ValDocumentsBuyerMauricioController.getBlock1Attachments(lstValorations[0].Id, true);
        Test.stopTest();

        Assert.areNotEqual(0, wrapper.size(), 'Should retrieve at least one AttachmentFile record');
    }

    @isTest
    static void getBlock1AttachmentsTest_NoLastPayroll() {

        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c];

        List<DocumentTypification__c> lstDocs = [SELECT Id, LastPayroll__c FROM DocumentTypification__c LIMIT 1];
        lstDocs[0].LastPayroll__c = false;
        update lstDocs;

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = ValDocumentsBuyerMauricioController.getBlock1Attachments(lstValorations[0].Id, true);
        Test.stopTest();

        Assert.areNotEqual(0, wrapper.size(), 'Should retrieve at least one AttachmentFile record');
    }

    @isTest
    static void getBlock1AttachmentsTest_NoPayroll() {

        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c];

        List<DocumentTypification__c> lstDocs = [SELECT Id, LastPayroll__c, Type__c FROM DocumentTypification__c LIMIT 1];
        lstDocs[0].LastPayroll__c = false;
        lstDocs[0].Type__c = 'DNI';
        update lstDocs;

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = ValDocumentsBuyerMauricioController.getBlock1Attachments(lstValorations[0].Id, true);
        Test.stopTest();

        Assert.areNotEqual(0, wrapper.size(), 'Should retrieve at least one AttachmentFile record');
    }

    @isTest
    static void getOtherRegimesTest() {
        List<Valoracion__c> lstValorations = [SELECT Id, OtherRegimes__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        Boolean result = ValDocumentsBuyerMauricioController.getOtherRegimes(lstValorations[0].Id);
        Test.stopTest();

        Assert.areEqual(lstValorations[0].OtherRegimes__c, result, 'The valoration and result should be equal.');
    }

    @isTest
    static void updateOtherRegimesTest() {

        List<Valoracion__c> lstValorations = [SELECT Id, OtherRegimes__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerMauricioController.updateOtherRegimes(lstValorations[0].Id, true);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, OtherRegimes__c FROM Valoracion__c LIMIT 1];
        Assert.areNotEqual(lstValorations[0].OtherRegimes__c, result[0].OtherRegimes__c, 'The valoration record OtherRegimes__c field hasn\'t change.');
        Assert.IsTrue(result[0].OtherRegimes__c, 'The valoration record has not the expected value for OtherRegimes__c.');
    }

    @isTest
    static void updateValoracionStageTest() {
        List<Valoracion__c> lstValorations = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerMauricioController.updateValoracionStage(lstValorations[0].Id);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Assert.areNotEqual(result[0].Stage__c, lstValorations[0].Stage__c, 'The valoration stage hasn\'t change.');
        Assert.isTrue(result[0].Stage__c == ValStartDocumentsHelper.VALORACION_PRE0_STAGE, 'The valoration stage isn\'t what was expected.');
    }

    @isTest
    static void getBlock2AttachmentsTest() {

        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstValoracion[0].Regimen_SS__c = 'Funcionario - Clases Pasivas;Régimen del Mar;RETA';
        update lstValoracion[0];

        List<DocumentTypification__c> lstDocuments = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        lstDocuments[0].Type__c = 'Resolución discapacidad';
        update lstDocuments;

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> result = ValDocumentsBuyerMauricioController.getBlock2Attachments(lstValoracion[0].Id, true, true, true);
        Test.stopTest();

        Assert.isFalse(result.isEmpty(), 'The returned files should be the same as the expected files');
    }
}