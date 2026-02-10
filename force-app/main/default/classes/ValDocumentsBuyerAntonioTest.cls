@IsTest
private class ValDocumentsBuyerAntonioTest {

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
    static void diseaseQuestionsAnsweredTest_NotAnswered(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        Boolean result = ValDocumentsBuyerAntonioController.diseaseQuestionsAnswered(val.Id);
        Test.stopTest();

        Assert.isFalse(result, 'The diseases questions shouldn\'t be answered.');
    }

    @isTest
    static void diseaseQuestionsAnsweredTest_Answered(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        List<DiseaseDetail__c> lstDiseases = [SELECT Id FROM DiseaseDetail__c];
        for(DiseaseDetail__c disease : lstDiseases) {
            disease.QuestionsAnswered__c = true;
        }
        update lstDiseases;

        Test.startTest();
        Boolean result = ValDocumentsBuyerAntonioController.diseaseQuestionsAnswered(val.Id);
        Test.stopTest();

        Assert.isTrue(result, 'The diseases questions should be answered.');
    }

    @isTest
    static void diseaseQuestionsAnsweredTest_NoDisease(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        List<DiseaseDetail__c> lstDiseases = [SELECT Id FROM DiseaseDetail__c];
        delete lstDiseases;

        Test.startTest();
        Boolean result = ValDocumentsBuyerAntonioController.diseaseQuestionsAnswered(val.Id);
        Test.stopTest();

        Assert.isFalse(result, 'No disease should be found.');
    }

    @isTest
    static void getDefaultScreenTest_Block0(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.Stage__c = 'Bloque 0';
        update val;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBlocksWrapper result = ValDocumentsBuyerAntonioController.getDefaultScreen(val.Id);
        Test.stopTest();

        Assert.isTrue(result.block0ScreenVisible, 'The method should return the block 0 is visible.');
    }
    
    @isTest
    static void getDefaultScreenTest_Block1(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValStartDocumentsHelper.AvailableBlocksWrapper result = ValDocumentsBuyerAntonioController.getDefaultScreen(val.Id);
        Test.stopTest();

        Assert.isTrue(result.block1ScreenVisible, 'The method should return the block 1 is visible.');
    }

    @isTest
    static void getDefaultScreenTest_Block2(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.Stage__c = 'Bloque 2';
        update val;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBlocksWrapper result = ValDocumentsBuyerAntonioController.getDefaultScreen(val.Id);
        Test.stopTest();

        Assert.isTrue(result.block2ScreenVisible, 'The method should return the block 2 is visible.');
    }

    @isTest
    static void getDefaultScreenTest_Block4(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.Stage__c = 'Bloque 4';
        update val;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBlocksWrapper result = ValDocumentsBuyerAntonioController.getDefaultScreen(val.Id);
        Test.stopTest();

        Assert.isTrue(result.block4ScreenVisible, 'The method should return the block 4 is visible.');
    }

    @isTest
    static void getDefaultScreenTest_Proposal(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.Stage__c = 'Propuesta';
        update val;

        Test.startTest();
        ValStartDocumentsHelper.AvailableBlocksWrapper result = ValDocumentsBuyerAntonioController.getDefaultScreen(val.Id);
        Test.stopTest();

        Assert.isTrue(result.block2ScreenVisible, 'The method should return the block 2 is visible.');
    }

    @isTest
    static void getValorationDiseasesTest() {
        
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        List<DiseaseDetail__c> result = ValDocumentsBuyerAntonioController.getValorationDiseases(val.Id);
        Test.stopTest();

        Assert.isFalse(result.isEmpty(), 'The method should return a list of diseases.');
    }

    @isTest
    static void getBlock1AttachmentsTest_SickLeave() {

        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c];

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = ValDocumentsBuyerAntonioController.getBlock1AttachmentsVisibility(lstValorations[0].Id, true);
        Test.stopTest();

        System.assertNotEquals(0, wrapper.size(), 'Should retrieve at least one AttachmentFile record');
    }

    @isTest
    static void getBlock1AttachmentsTest_Unemployment() {

        List<LaborSituationDetail__c> lstLaborSituation = [SELECT Id FROM LaborSituationDetail__c];
        lstLaborSituation[0].Type__c = ValStartDocumentsHelper.UNEMPLOYED_LABORAL_SITUATION_TYPE;
        update lstLaborSituation[0];

        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c];

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = ValDocumentsBuyerAntonioController.getBlock1AttachmentsVisibility(lstValorations[0].Id, true);
        Test.stopTest();

        System.assertNotEquals(0, wrapper.size(), 'Should retrieve at least one AttachmentFile record');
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
        List<ValStartDocumentsHelper.AttachmentFile> result = ValDocumentsBuyerAntonioController.getBlock2AttachmentsVisibility(lstValoracion[0].Id, true, true, true);
        Test.stopTest();

        Assert.isFalse(result.isEmpty(), 'The returned files should be the same as the expected files');
    }

    @isTest
    static void getAccountNameTest() {
        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        String result = ValDocumentsBuyerAntonioController.getAccountName(lstValorations[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The method should return a string.');
    }

    @isTest
    static void getOtherRegimesTest() {
        List<Valoracion__c> lstValorations = [SELECT Id, OtherRegimes__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        Boolean result = ValDocumentsBuyerAntonioController.getOtherRegimes(lstValorations[0].Id);
        Test.stopTest();

        Assert.areEqual(lstValorations[0].OtherRegimes__c, result, 'The valoration and result should be equal.');
    }

    @isTest
    static void updateValoracionStageTest() {
        List<Valoracion__c> lstValorations = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerAntonioController.updateValoracionStage(lstValorations[0].Id);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Assert.areNotEqual(result[0].Stage__c, lstValorations[0].Stage__c, 'The valoration stage hasn\'t change.');
        Assert.isTrue(result[0].Stage__c == ValStartDocumentsHelper.VALORACION_PRE0_STAGE, 'The valoration stage isn\'t what was expected.');
    }

    @isTest
    static void updateIncreasePensionFieldsTest() {

        List<Valoracion__c> lstValorations = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerAntonioController.updateIncreasePensionFields(lstValorations[0].Id, true, true, true);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, HasDependency__c, HasDisability__c, HasLifeInsurance__c FROM Valoracion__c LIMIT 1];
        Assert.isTrue(result[0].HasDependency__c, 'The valoracion record has not the expected value for HasDependency__c.');
        Assert.isTrue(result[0].HasDisability__c, 'The valoracion record has not the expected value for HasDisability__c.');
        Assert.isTrue(result[0].HasLifeInsurance__c, 'The valoracion record has not the expected value for HasLifeInsurance__c.');
    }

    @isTest
    static void updateQuestionsAnsweredTest() {

        List<DiseaseDetail__c> lstDiseaseDetail = [SELECT Id, QuestionsAnswered__c FROM DiseaseDetail__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerAntonioController.updateQuestionsAnswered(lstDiseaseDetail[0].Id);
        Test.stopTest();

        List<DiseaseDetail__c> result = [SELECT Id, QuestionsAnswered__c FROM DiseaseDetail__c LIMIT 1];
        Assert.areNotEqual(lstDiseaseDetail[0].QuestionsAnswered__c, result[0].QuestionsAnswered__c, 'The disease detail record QuestionsAnswered__c field hasn\'t change.');
        Assert.isTrue(result[0].QuestionsAnswered__c, 'The disease detail record has not the expected value for QuestionsAnswered__c.');
    }

    @isTest
    static void updateOtherRegimesTest() {

        List<Valoracion__c> lstValorations = [SELECT Id, OtherRegimes__c FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerAntonioController.updateOtherRegimes(lstValorations[0].Id, true);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, OtherRegimes__c FROM Valoracion__c LIMIT 1];
        Assert.areNotEqual(lstValorations[0].OtherRegimes__c, result[0].OtherRegimes__c, 'The valoration record OtherRegimes__c field hasn\'t change.');
        Assert.IsTrue(result[0].OtherRegimes__c, 'The valoration record has not the expected value for OtherRegimes__c.');
    }

    @isTest
    static void isIncreasePensionSentTest() {

        List<Valoracion__c> lstValorations = [SELECT Id, IncreasePensionSent__c, HasDependency__c, HasDisability__c, HasLifeInsurance__c FROM Valoracion__c LIMIT 1];
        lstValorations[0].IncreasePensionSent__c = true;
        update lstValorations;

        Test.startTest();
        ValStartDocumentsHelper.IncreasePensionWrapper result = ValDocumentsBuyerAntonioController.isIncreasePensionSent(lstValorations[0].Id);
        Test.stopTest();

        Assert.IsTrue(result.increasePensionSent, 'The valoration record has not the expected value for IncreasePensionSent__c.');
    }

    @isTest
    static void getValorationResult() {
        List<Valoracion__c> val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val[0].ExpectedPension__c = 1600;
        val[0].NegativeValorationReason__c = 'Test reason.';
        update val;

        Test.startTest();
        Valoracion__c result = ValDocumentsBuyerAntonioController.getValorationResult(val[0].Id);
        Test.stopTest();

        Assert.areEqual(result.ExpectedPension__c, val[0].ExpectedPension__c, 'The valoracion record has not the expected value for ExpectedPension__c.');
        Assert.areEqual(result.NegativeValorationReason__c, val[0].NegativeValorationReason__c, 'The valoracion record has not the expected value for NegativeValorationReason__c.');
    }
}