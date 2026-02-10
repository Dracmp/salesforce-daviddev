@isTest
private class DocumentTypificationServiceTest {

    @testSetup
    static void setupTestData() {
        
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
    
        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = acct.Id,
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert contentDocumentLink;
    }
    
    static testMethod void testHandleFirstValorationDocument() {
        DocumentTypification__c doc = [SELECT Id, Valoracion__c FROM DocumentTypification__c LIMIT 1];
        
        DocumentTypificationService.DocumentTypificationServiceImpl service = new DocumentTypificationService.DocumentTypificationServiceImpl();
        
        Test.startTest();
            service.handleFirstValorationDocument(new List<DocumentTypification__c>{ doc });
        Test.stopTest();
        
        Valoracion__c updatedValoracion = [
            SELECT Id, First_Document_Added__c 
            FROM Valoracion__c 
            WHERE Id = :doc.Valoracion__c
        ];
        System.assertEquals(true, updatedValoracion.First_Document_Added__c, 
            'El campo First_Document_Added__c debería estar establecido en true.');
    }
}