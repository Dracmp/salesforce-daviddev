@IsTest
private class ValDocumentsBuyerCarolinaTest {
    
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
    static void getNotificationDateTest() {
        List<Valoracion__c> lstVals = [SELECT Id, NotificationDate__c, NotificationDateSent__c, Opportunity__r.Account.ComunidadAutonoma__pc FROM Valoracion__c LIMIT 1];

        Test.startTest();
        Valoracion__c result = ValDocumentsBuyerCarolinaController.getNotificationDate(lstVals[0].Id);
        Test.stopTest();
    }

    @isTest
    static void getAccountNameTest() {
        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        String result = ValDocumentsBuyerCarolinaController.getAccountName(lstValorations[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The method should return a string.');
    }

    @isTest
    static void updateValorationFieldTest_Date() {
        List<Valoracion__c> lstVals = [SELECT Id, NotificationDate__c FROM Valoracion__c LIMIT 1];

        String testDate = '2024-01-01';
        Test.startTest();
        ValDocumentsBuyerCarolinaController.updateValorationField(lstVals[0].Id, testDate, 'date', 'NotificationDate__c');
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, NotificationDate__c FROM Valoracion__c LIMIT 1];
        Assert.areNotEqual(lstVals[0].NotificationDate__c, result[0].NotificationDate__c, 'The field should have a new date.');
    }

    @isTest
    static void updateValorationFieldTest_Checkbox() {
        List<Valoracion__c> lstVals = [SELECT Id, NotificationDateSent__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerCarolinaController.updateValorationField(lstVals[0].Id, 'true', 'checkbox', 'NotificationDateSent__c');
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, NotificationDateSent__c FROM Valoracion__c LIMIT 1];
        Assert.areNotEqual(lstVals[0].NotificationDateSent__c, result[0].NotificationDateSent__c, 'The field should have a new value.');
        Assert.isTrue(result[0].NotificationDateSent__c, 'The field is not as expected.');
    }

    @isTest
    static void getBlock0AttachmentsVisibilityTest() {

        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c LIMIT 1];

        List<DocumentTypification__c> lstDocuments = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        lstDocuments[0].Type__c = 'Resolución inicial INSS IP';
        update lstDocuments;

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> result = ValDocumentsBuyerCarolinaController.getBlock0AttachmentsVisibility(lstValoracion[0].Id, false, false);
        Test.stopTest();

        Assert.isFalse(result.isEmpty(), 'The returned files should be the same as the expected files');
    }

    @isTest
    static void updateValoracionStageTest() {
        List<Valoracion__c> lstValoracion = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerCarolinaController.updateValoracionStage(lstValoracion[0].Id);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Assert.areNotEqual(lstValoracion[0].Stage__c, result[0].Stage__c, 'The Stage__c field should have a new value.');
        Assert.areEqual(ValStartDocumentsHelper.VALORACION_BLOCK0_STAGE, result[0].Stage__c, 'The Stage__c field is not as expected.');
    }

    @IsTest
    static void getMedicalTribunalDateTest() {
        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        INSSResolution__c result = ValDocumentsBuyerCarolinaController.getMedicalTribunalDate(lstValoracion[0].Id);
        Test.stopTest();
        Assert.isNotNull(result, 'The returned values should not be empty.');
    }

    @IsTest
    static void getMedicalTribunalDateTest_Null() {

        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];
        List<INSSResolution__c> lstINSSResolution = [SELECT Id FROM INSSResolution__c WHERE Valoration__c = :lstValoracion[0].Id];
        delete lstINSSResolution;

        Test.startTest();
        INSSResolution__c result = ValDocumentsBuyerCarolinaController.getMedicalTribunalDate(lstValoracion[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The returned values should not be empty.');
    }
}