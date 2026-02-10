@IsTest
private class ValDocumentsBuyerPabloTest {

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
    static void getBlock2AttachmentsTest() {

        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c LIMIT 1];
        lstValoracion[0].Regimen_SS__c = 'Funcionario - Clases Pasivas;Régimen del Mar;RETA';
        update lstValoracion[0];

        List<DocumentTypification__c> lstDocuments = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        lstDocuments[0].Type__c = 'Resolución discapacidad';
        update lstDocuments;

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> result = ValDocumentsBuyerPabloController.getBlock2Attachments(lstValoracion[0].Id, true, true, true, true);
        Test.stopTest();

        Assert.isFalse(result.isEmpty(), 'The returned files should be the same as the expected files');
    }

    @isTest
    static void updateValoracionStageTest() {
        List<Valoracion__c> lstValorations = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerPabloController.updateValoracionStage(lstValorations[0].Id);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Assert.areNotEqual(result[0].Stage__c, lstValorations[0].Stage__c, 'The valoration stage hasn\'t change.');
        Assert.isTrue(result[0].Stage__c == ValStartDocumentsHelper.VALORACION_BLOCK0_STAGE, 'The valoration stage isn\'t what was expected.');
    }

    @isTest
    static void getBlockINSSResolution_OK() {

        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        INSSResolution__c result = ValDocumentsBuyerPabloController.getINSSResolutionByValoration(lstValoracion[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'No record was returned.');
    }

    @isTest
    static void getBlockINSSResolution_KO() {

        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c LIMIT 1];

        List<INSSResolution__c> lstINSSResolution = [SELECT Id FROM INSSResolution__c LIMIT 1];
        delete lstINSSResolution;

        Test.startTest();
        INSSResolution__c result = ValDocumentsBuyerPabloController.getINSSResolutionByValoration(lstValoracion[0].Id);
        Test.stopTest();

        Assert.isNUll(result, 'No record should have beeen found.');
    }

    @isTest
    static void updatePensionFieldsTest() {

        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c LIMIT 1];
        List<INSSResolution__c> lstInss = [SELECT Id, WorkedAfterPension__c FROM INSSResolution__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerPabloController.updatePensionFields(lstValorations[0].Id, true);
        Test.stopTest();

        List<INSSResolution__c> result = [SELECT Id, WorkedAfterPension__c FROM INSSResolution__c LIMIT 1];

        Assert.areNotEqual(result[0].WorkedAfterPension__c, lstInss[0].WorkedAfterPension__c, 'The INSS resolution worked after pension field hasn\'t change.');
        Assert.isTrue(result[0].WorkedAfterPension__c, 'The INSS resolution worked after pension isn\'t what was expected.');
    }

    @isTest
    static void isIncreasePensionSentTest() {

        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        Valoracion__c result = ValDocumentsBuyerPabloController.isIncreasePensionSent(lstValorations[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The valoration record wasn\'t found.');
    }

    @isTest
    static void createINSS() {

        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        INSSResolution__c result = ValDocumentsBuyerPabloController.createINSSResolution(lstValorations[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The valoration record wasn\'t found.');
    }
}