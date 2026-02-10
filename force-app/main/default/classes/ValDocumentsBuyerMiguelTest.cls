@IsTest
private class ValDocumentsBuyerMiguelTest {
    
    @TestSetup
    static void makeData(){
        
        Account acct = new Account(
            FirstName = 'Account',
            LastName = 'Test',
            PersonBirthdate = System.today() + 1,
            PersonEmail = 'testemail@gmail.com',
            Phone = '653134565',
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
    static void getAccountNameTest() {
        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        String result = ValDocumentsBuyerMiguelController.getAccountName(lstValorations[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The method should return a string.');
    }

    @isTest
    static void getBlock1AttachmentsVisibility() {

        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        
        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> result = ValDocumentsBuyerMiguelController.getBlock1AttachmentsVisibility(lstVals[0].Id);
        Test.stopTest();

        Assert.areNotEqual(0, result.size(), 'Should retrieve at least one AttachmentFile record');
    }

    @isTest
    static void getBlock2AttachmentsVisibility() {

        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstVals[0].Incapacity__c = true;
        lstVals[0].DeathCertificate__c = true;
        update lstVals;

        List<DocumentTypification__c> lstDocument = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        lstDocument[0].Type__c = 'Resolución INSS';
        update lstDocument;
        
        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> result = ValDocumentsBuyerMiguelController.getBlock2AttachmentsVisibility(lstVals[0].Id);
        Test.stopTest();

        Assert.areNotEqual(0, result.size(), 'Should retrieve at least one AttachmentFile record');
    }

    @isTest
    static void isLossCauseSentTest() {

        List<Valoracion__c> lstValorations = [SELECT LossCauseSent__c, Incapacity__c, DeathCertificate__c, PermanentIncapacityDocument__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        Valoracion__c val = ValDocumentsBuyerMiguelController.isLossCauseSent(lstValorations[0].Id);
        Test.stopTest();

        Assert.areEqual(lstValorations[0].LossCauseSent__c, val.LossCauseSent__c, 'The valoration record has not the expected value for LossCauseSent__c.');
        Assert.areEqual(lstValorations[0].Incapacity__c, val.Incapacity__c, 'The valoration record has not the expected value for Incapacity__c.');
    }

    @isTest
    static void updateValoracionStageTest() {
        List<Valoracion__c> lstValorations = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerMiguelController.updateValoracionStage(lstValorations[0].Id);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Assert.areNotEqual(result[0].Stage__c, lstValorations[0].Stage__c, 'The valoration stage hasn\'t change.');
        Assert.isTrue(result[0].Stage__c == ValStartDocumentsHelper.VALORACION_PRE0_STAGE, 'The valoration stage isn\'t what was expected.');
    }

    @isTest
    static void updateLossCauseFieldsTest_Incapacity() {
        List<Valoracion__c> lstValorations = [SELECT Id, Incapacity__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerMiguelController.updateLossCauseFields(lstValorations[0].Id, true, false);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, Incapacity__c FROM Valoracion__c LIMIT 1];

        Assert.areNotEqual(result[0].Incapacity__c, lstValorations[0].Incapacity__c, 'The valoration incapacity field hasn\'t change.');
        Assert.isTrue(result[0].Incapacity__c, 'The valoration incapacity field should be true.');
    }

    @isTest
    static void updateLossCauseFieldsTest_DeathCertificate() {
        List<Valoracion__c> lstValorations = [SELECT Id, DeathCertificate__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerMiguelController.updateLossCauseFields(lstValorations[0].Id, false, true);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, DeathCertificate__c FROM Valoracion__c LIMIT 1];

        Assert.areNotEqual(result[0].DeathCertificate__c, lstValorations[0].DeathCertificate__c, 'The valoration death certificate field hasn\'t change.');
        Assert.isTrue(result[0].DeathCertificate__c, 'The valoration death certificate field should be true.');
    }

    @isTest
    static void updateIncapacityDocumentTypeTest() {
        List<Valoracion__c> lstValorations = [SELECT Id, PermanentIncapacityDocument__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerMiguelController.updateIncapacityDocumentType(lstValorations[0].Id, true, true);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, PermanentIncapacityDocument__c FROM Valoracion__c LIMIT 1];

        Assert.areNotEqual(result[0].PermanentIncapacityDocument__c, lstValorations[0].PermanentIncapacityDocument__c, 'The valoration permanent incapacity document field hasn\'t change.');
        Assert.areEqual(result[0].PermanentIncapacityDocument__c, 'Resolución INSS', 'The valoration permanent incapacity document field should be true.');
    }
}