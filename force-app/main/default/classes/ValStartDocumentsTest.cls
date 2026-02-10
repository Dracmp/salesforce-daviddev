@isTest
private class ValStartDocumentsTest {
    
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
        String result = ValStartDocumentsController.getAccountName(lstValorations[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The method should return a string.');
    }

    @isTest
    static void getBuyerPersonaTest_Antonio() {
        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = ValStartDocumentsController.getBuyerPersona(lstVals[0].Id);
        Test.stopTest();

        Assert.isTrue(result.antonio, 'The result wasn\'t what was expected.');
    }

    @isTest
    static void getBuyerPersonaTest_Carolina() {
        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstVals[0].BuyerPersona__c = ValStartDocumentsHelper.CAROLINA_BUYER_PERSONA;
        update lstVals;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = ValStartDocumentsController.getBuyerPersona(lstVals[0].Id);
        Test.stopTest();

        Assert.isTrue(result.carolina, 'The result wasn\'t what was expected.');
    }

    @isTest
    static void getBuyerPersonaTest_Mauricio() {
        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstVals[0].BuyerPersona__c = ValStartDocumentsHelper.MAURICIO_BUYER_PERSONA;
        update lstVals;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = ValStartDocumentsController.getBuyerPersona(lstVals[0].Id);
        Test.stopTest();

        Assert.isTrue(result.mauricio, 'The result wasn\'t what was expected.');
    }

    @isTest
    static void getBuyerPersonaTest_Montse() {
        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstVals[0].BuyerPersona__c = ValStartDocumentsHelper.MONTSE_BUYER_PERSONA;
        update lstVals;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = ValStartDocumentsController.getBuyerPersona(lstVals[0].Id);
        Test.stopTest();

        Assert.isTrue(result.montse, 'The result wasn\'t what was expected.');
    }

    @isTest
    static void getBuyerPersonaTest_Pablo() {
        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstVals[0].BuyerPersona__c = ValStartDocumentsHelper.PABLO_BUYER_PERSONA;
        update lstVals;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = ValStartDocumentsController.getBuyerPersona(lstVals[0].Id);
        Test.stopTest();

        Assert.isTrue(result.pablo, 'The result wasn\'t what was expected.');
    }

    @isTest
    static void getBuyerPersonaTest_Manuel() {
        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstVals[0].BuyerPersona__c = ValStartDocumentsHelper.MANUEL_BUYER_PERSONA;
        update lstVals;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = ValStartDocumentsController.getBuyerPersona(lstVals[0].Id);
        Test.stopTest();

        Assert.isTrue(result.manuel, 'The result wasn\'t what was expected.');
    }

    @isTest
    static void getBuyerPersonaTest_Marta() {
        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstVals[0].BuyerPersona__c = ValStartDocumentsHelper.MARTA_BUYER_PERSONA;
        update lstVals;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = ValStartDocumentsController.getBuyerPersona(lstVals[0].Id);
        Test.stopTest();

        Assert.isTrue(result.marta, 'The result wasn\'t what was expected.');
    }

    @isTest
    static void getBuyerPersonaTest_Miguel() {
        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstVals[0].BuyerPersona__c = ValStartDocumentsHelper.MIGUEL_BUYER_PERSONA;
        update lstVals;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = ValStartDocumentsController.getBuyerPersona(lstVals[0].Id);
        Test.stopTest();

        Assert.isTrue(result.miguel, 'The result wasn\'t what was expected.');
    }

    @isTest
    static void getBuyerPersonaTest_Alfredo() {
        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstVals[0].BuyerPersona__c = ValStartDocumentsHelper.ALFREDO_BUYER_PERSONA;
        update lstVals;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = ValStartDocumentsController.getBuyerPersona(lstVals[0].Id);
        Test.stopTest();

        Assert.isTrue(result.alfredo, 'The result wasn\'t what was expected.');
    }

    @isTest
    static void getBuyerPersonaTest_Encarna() {
        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstVals[0].BuyerPersona__c = ValStartDocumentsHelper.ENCARNA_BUYER_PERSONA;
        update lstVals;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBuyerPersonaWrapper result = ValStartDocumentsController.getBuyerPersona(lstVals[0].Id);
        Test.stopTest();

        Assert.isTrue(result.encarna, 'The result wasn\'t what was expected.');
    }
}