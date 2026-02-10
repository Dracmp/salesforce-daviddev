@IsTest
private class valDocumentsBuyerMontseTest {
    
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
            BuyerPersona__c = 'persona_9',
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

        DocumentTypification__c doc2 = new DocumentTypification__c(
            Name = 'Test DocumentTypification',
            Account__c = acct.Id,
            Status__c = 'Pendiente de validar',
            Valoracion__c = val.Id,
            Type__c = 'Informe médico'
        );
        insert doc2;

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
    static void updateValoracionStageTest() {
        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        valDocumentsBuyerMontseController.updateValoracionStage(val.Id);
        Test.stopTest();

        Valoracion__c result = [SELECT Id, Stage__c FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Assert.areNotEqual(val.Stage__c, result.Stage__c, 'The valoration stage wasn\'t changed.');
        Assert.areEqual(result.Stage__c, ValStartDocumentsHelper.VALORACION_BLOCK0_STAGE, 'The valoration stage wasn\'t updated to the expected stage.');
    }

    @isTest
    static void getBlock1AttachmentsVisibilityTest() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> result = valDocumentsBuyerMontseController.getBlock1AttachmentsVisibility(val.Id);
        Test.stopTest();

        Assert.isFalse(result.isEmpty(), 'The method returned an empty documents list.');
        Assert.areEqual(result[0].name, 'DNI', 'The list first document should be the DNI.');
    }

    @isTest
    static void documentTypificationTest() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        Map<String, Object> result = valDocumentsBuyerMontseController.documentTypification(val.Id);
        Test.stopTest();

        System.assertEquals(true, result.containsKey('status'), 'Debe contener clave "success".');
    }

    @isTest
    static void getBlock2AttachmentsTest() {

        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];
        lstValoracion[0].Regimen_SS__c = 'Funcionario - Clases Pasivas;Régimen del Mar;RETA';
        update lstValoracion[0];

        List<DocumentTypification__c> lstDocuments = [SELECT Id, Type__c FROM DocumentTypification__c LIMIT 1];
        lstDocuments[0].Type__c = 'Resolución discapacidad';
        update lstDocuments;

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> result = valDocumentsBuyerMontseController.getBlock2Attachments(lstValoracion[0].Id, true, true, true, true);
        Test.stopTest();

        Assert.isFalse(result.isEmpty(), 'The returned files should be the same as the expected files');
    }

    @isTest
    static void updatePensionFieldsTest() {

        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];
        List<INSSResolution__c> lstInss = [SELECT Id, WorkedAfterPension__c FROM INSSResolution__c LIMIT 1];

        Test.startTest();
        valDocumentsBuyerMontseController.updatePensionFields(lstValorations[0].Id, true);
        Test.stopTest();

        List<INSSResolution__c> result = [SELECT Id, WorkedAfterPension__c FROM INSSResolution__c LIMIT 1];

        Assert.areNotEqual(result[0].WorkedAfterPension__c, lstInss[0].WorkedAfterPension__c, 'The INSS resolution worked after pension field hasn\'t change.');
        Assert.isTrue(result[0].WorkedAfterPension__c, 'The INSS resolution worked after pension isn\'t what was expected.');
    }

    @isTest
    static void isIncreasePensionSentTest() {

        List<Valoracion__c> lstValorations = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        Valoracion__c result = valDocumentsBuyerMontseController.isIncreasePensionSent(lstValorations[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The valoration record wasn\'t found.');
    }

    @isTest
    static void updateIncreasePensionFieldsTest() {

        List<Valoracion__c> lstValorations = [SELECT Id, Stage__c FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        valDocumentsBuyerMontseController.updateIncreasePensionFields(lstValorations[0].Id, true, true, true);
        Test.stopTest();

        List<Valoracion__c> result = [SELECT Id, HasDependency__c, HasDisability__c, HasLifeInsurance__c FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];
        Assert.isTrue(result[0].HasDependency__c, 'The valoracion record has not the expected value for HasDependency__c.');
        Assert.isTrue(result[0].HasDisability__c, 'The valoracion record has not the expected value for HasDisability__c.');
        Assert.isTrue(result[0].HasLifeInsurance__c, 'The valoracion record has not the expected value for HasLifeInsurance__c.');
    }

    @isTest
    static void diseaseQuestionsAnsweredTest_NotAnswered(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        Boolean result = valDocumentsBuyerMontseController.diseaseQuestionsAnswered(val.Id);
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
        Boolean result = valDocumentsBuyerMontseController.diseaseQuestionsAnswered(val.Id);
        Test.stopTest();

        Assert.isTrue(result, 'The diseases questions should be answered.');
    }

    @isTest
    static void diseaseQuestionsAnsweredTest_NoDisease(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        List<DiseaseDetail__c> lstDiseases = [SELECT Id FROM DiseaseDetail__c];
        delete lstDiseases;

        Test.startTest();
        Boolean result = valDocumentsBuyerMontseController.diseaseQuestionsAnswered(val.Id);
        Test.stopTest();

        Assert.isFalse(result, 'No disease should be found.');
    }

    @isTest
    static void getValorationDiseasesTest() {
        
        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        List<DiseaseDetail__c> result = valDocumentsBuyerMontseController.getValorationDiseases(val.Id);
        Test.stopTest();

        Assert.isFalse(result.isEmpty(), 'The method should return a list of diseases.');
    }

    @isTest
    static void getValorationResultTest() {
        List<Valoracion__c> val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];
        val[0].ExpectedPension__c = 1600;
        val[0].NegativeValorationReason__c = 'Test reason.';
        update val;

        Test.startTest();
        Valoracion__c result = valDocumentsBuyerMontseController.getValorationResult(val[0].Id);
        Test.stopTest();

        Assert.areEqual(result.ExpectedPension__c, val[0].ExpectedPension__c, 'The valoracion record has not the expected value for ExpectedPension__c.');
        Assert.areEqual(result.NegativeValorationReason__c, val[0].NegativeValorationReason__c, 'The valoracion record has not the expected value for NegativeValorationReason__c.');
    }

    @IsTest
    static void getMedicalTribunalDateTest() {
        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        INSSResolution__c result = valDocumentsBuyerMontseController.getMedicalTribunalDate(lstValoracion[0].Id);
        Test.stopTest();
        Assert.isNotNull(result, 'The returned values should not be empty.');
    }

    @IsTest
    static void getMedicalTribunalDateTest_Null() {

        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];
        List<INSSResolution__c> lstINSSResolution = [SELECT Id FROM INSSResolution__c WHERE Valoration__c = :lstValoracion[0].Id];
        delete lstINSSResolution;

        Test.startTest();
        INSSResolution__c result = valDocumentsBuyerMontseController.getMedicalTribunalDate(lstValoracion[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The returned values should not be empty.');
    }

    @isTest
    static void getNotificationDateTest() {
        List<Valoracion__c> lstVals = [SELECT Id, NotificationDate__c, NotificationDateSent__c, Opportunity__r.Account.ComunidadAutonoma__pc FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        Valoracion__c result = valDocumentsBuyerMontseController.getNotificationDate(lstVals[0].Id);
        Test.stopTest();
    }

    @isTest
    static void getBlockINSSResolution_OK() {

        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        Test.startTest();
        INSSResolution__c result = valDocumentsBuyerMontseController.getINSSResolutionByValoration(lstValoracion[0].Id);
        Test.stopTest();

        Assert.isNotNull(result, 'No record was returned.');
    }

    @isTest
    static void getBlockINSSResolution_KO() {

        List<Valoracion__c> lstValoracion = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Valoracion' LIMIT 1];

        List<INSSResolution__c> lstINSSResolution = [SELECT Id FROM INSSResolution__c LIMIT 1];
        delete lstINSSResolution;

        Test.startTest();
        INSSResolution__c result = valDocumentsBuyerMontseController.getINSSResolutionByValoration(lstValoracion[0].Id);
        Test.stopTest();

        Assert.isNUll(result, 'No record should have beeen found.');
    }

}