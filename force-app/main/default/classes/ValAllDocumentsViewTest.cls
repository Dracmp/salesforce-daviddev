@IsTest
private class ValAllDocumentsViewTest {
    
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
    static void getRequiredDocumentsTest_Antonio() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        DocumentTypificationTriggerHelper.ValorationDocuments result = new DocumentTypificationTriggerHelper.ValorationDocuments();
        result = ValAllDocumentsViewController.getRequiredDocuments(val.Id);
        Test.stopTest();
    }

    @isTest
    static void getRequiredDocumentsTest_Carolina() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.CAROLINA_BUYER_PERSONA;
        update val;

        Test.startTest();
        DocumentTypificationTriggerHelper.ValorationDocuments result = ValAllDocumentsViewController.getRequiredDocuments(val.Id);
        Test.stopTest();
    }

    @isTest
    static void getRequiredDocumentsTest_Mauricio() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MAURICIO_BUYER_PERSONA;
        update val;

        Test.startTest();
        DocumentTypificationTriggerHelper.ValorationDocuments result = ValAllDocumentsViewController.getRequiredDocuments(val.Id);
        Test.stopTest();
    }

    @isTest
    static void getRequiredDocumentsTest_Montse() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MONTSE_BUYER_PERSONA;
        update val;

        Test.startTest();
        DocumentTypificationTriggerHelper.ValorationDocuments result = ValAllDocumentsViewController.getRequiredDocuments(val.Id);
        Test.stopTest();
    }

    @isTest
    static void getRequiredDocumentsTest_Marta() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MARTA_BUYER_PERSONA;
        update val;

        Test.startTest();
        DocumentTypificationTriggerHelper.ValorationDocuments result = ValAllDocumentsViewController.getRequiredDocuments(val.Id);
        Test.stopTest();
    }

    @isTest
    static void getRequiredDocumentsTest_Miguel() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MIGUEL_BUYER_PERSONA;
        update val;

        Test.startTest();
        DocumentTypificationTriggerHelper.ValorationDocuments result = ValAllDocumentsViewController.getRequiredDocuments(val.Id);
        Test.stopTest();
    }

    @isTest
    static void getRequiredDocumentsTest_Alfredo() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.ALFREDO_BUYER_PERSONA;
        update val;

        Test.startTest();
        DocumentTypificationTriggerHelper.ValorationDocuments result = ValAllDocumentsViewController.getRequiredDocuments(val.Id);
        Test.stopTest();
    }

    @isTest
    static void getRequiredDocumentsTest_Manuel() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MANUEL_BUYER_PERSONA;
        update val;

        Test.startTest();
        DocumentTypificationTriggerHelper.ValorationDocuments result = ValAllDocumentsViewController.getRequiredDocuments(val.Id);
        Test.stopTest();
    }

    @isTest
    static void getRequiredDocumentsTest_Encarna() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.ENCARNA_BUYER_PERSONA;
        update val;

        Test.startTest();
        DocumentTypificationTriggerHelper.ValorationDocuments result = ValAllDocumentsViewController.getRequiredDocuments(val.Id);
        Test.stopTest();
    }

    @isTest
    static void getValorationDocuments() {

        DiseaseDetail__c diseaseDetail = [SELECT Id FROM DiseaseDetail__c LIMIT 1];
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];
        doc.DiseaseDetail__c = diseaseDetail.Id;
        update doc;

        Test.startTest();
        List<ValAllDocumentsViewController.DocumentWrapper> result = ValAllDocumentsViewController.getValorationDocuments(val.Id);
        Test.stopTest();
    }

    @isTest
    static void getValorationDocuments_Payroll() {

        DiseaseDetail__c diseaseDetail = [SELECT Id FROM DiseaseDetail__c LIMIT 1];
        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MAURICIO_BUYER_PERSONA;
        update val;

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = DocumentTypificationTriggerHelper.PAYROLLS_DOCUMENT_TYPIFICATION;
        update doc;

        Test.startTest();
        List<ValAllDocumentsViewController.DocumentWrapper> result = ValAllDocumentsViewController.getValorationDocuments(val.Id);
        Test.stopTest();
    }
}