@IsTest
private with sharing class ValDocumentsBuyerAlfredoTest {
    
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
            Regimen_SS__c = DocumentTypificationTriggerHelper.RETA_ACCOUNT_REGIME_SS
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
    static void getAccountNameTest(){
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        
        Test.startTest();
        string accountName = ValDocumentsBuyerAlfredoController.getAccountName(val.Id);
        Test.stopTest();

        Account acc = [SELECT Id, LastName FROM Account LIMIT 1];

        Assert.isNotNull(accountName, 'An account name wasn\' found.');
        Assert.areEqual(accountName, acc.LastName, 'The account name doesn\'t match.');
    }

    @isTest
    static void getChildrenNumberTest(){
        Valoracion__c val = [SELECT Id, ChildrenNumber__c FROM Valoracion__c LIMIT 1];
        val.ChildrenNumber__c = 1;
        update val;
        
        Test.startTest();
        Valoracion__c result = ValDocumentsBuyerAlfredoController.getChildrenNumber(val.Id);
        Test.stopTest();

        Assert.isNotNull(result.ChildrenNumber__c, 'A valoration children number wasn\' found.');
        Assert.areEqual(result.ChildrenNumber__c, val.ChildrenNumber__c, 'The valoration children number name doesn\'t match.');
    }

    @isTest
    static void updateValoracionStageTest() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerAlfredoController.updateValoracionStage(val.Id);
        Test.stopTest();

        Valoracion__c result = [SELECT Id, Stage__c FROM Valoracion__c WHERE Id = :val.Id];
        Assert.areEqual(ValStartDocumentsHelper.VALORACION_PRE0_STAGE, result.Stage__c, 'Valoration Stage not as expected');
    }

    @isTest
    static void getBlock1AttachmentsVisibilityTest(){

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        List<ValStartDocumentsHelper.AttachmentFile> result = ValDocumentsBuyerAlfredoController.getBlock1AttachmentsVisibility(val.Id);
        Test.stopTest();

        Assert.areNotEqual(result.size(), 0, 'Error getting attachments visibility.');
    }

    @isTest
    static void updateIncapacityDocumentTypeTest() {
       
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDocumentsBuyerAlfredoController.updateIncapacityDocumentType(val.Id, true, false);
        Test.stopTest();

        Valoracion__c result = [SELECT PermanentIncapacityDocument__c FROM Valoracion__c LIMIT 1];

        Assert.isTrue(result.PermanentIncapacityDocument__c == ValDocumentsBuyerAlfredoController.INSS_RESOLUTION_INCAPACITY_DOCUMENT, 'The premanent incapacity should be true');

    }
}