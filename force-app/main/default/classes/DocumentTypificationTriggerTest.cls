@IsTest
private class DocumentTypificationTriggerTest {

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
    static void checkValidatedDocumentsTest_AnotonioBlock1_LeaveSick() {

        Valoracion__c val = [SELECT Id, Regimen_SS__c FROM Valoracion__c LIMIT 1];
        val.Regimen_SS__c = 'Funcionario - Clases Pasivas;RETA;Régimen del Mar';
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        
        Test.startTest();
        update docTyp;
        Test.stopTest();
    }
    
    @isTest
    static void checkValidatedDocumentsTest_AnotonioBlock1_Unemploymed() {

        Valoracion__c val = [SELECT Id, Regimen_SS__c FROM Valoracion__c LIMIT 1];
        val.Regimen_SS__c = 'Funcionario - Clases Pasivas;RETA;Régimen del Mar';
        update val;

        LaborSituationDetail__c laboralSituation = [SELECT Id, Type__c FROM LaborSituationDetail__c LIMIT 1];
        laboralSituation.Type__c = DocumentTypificationTriggerHelper.UNEMPLOYED_LABORAL_SITUATION_TYPE;
        update laboralSituation;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        
        Test.startTest();
        update docTyp;
        Test.stopTest();
    } 

    @isTest
    static void checkValidatedDocumentsTest_CarolinaBlock0() {

        Valoracion__c val = [SELECT Id, Regimen_SS__c FROM Valoracion__c LIMIT 1];
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.CAROLINA_BUYER_PERSONA;
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK0_STAGE;
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        docTyp.Type__c = DocumentTypificationTriggerHelper.INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION;
        update docTyp;

        Account acct = [SELECT Id FROM Account LIMIT 1];
        DocumentTypification__c docInsert = new DocumentTypification__c(
            Name = 'Test DocumentTypification 2',
            Account__c = acct.Id,
            Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION,
            Valoracion__c = val.Id,
            Type__c = DocumentTypificationTriggerHelper.ICAMS_DOCUMENT_TYPIFICATION
        );
        insert docInsert;
        
        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_MauricioBlock1_SickLeave() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK1_STAGE;
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MAURICIO_BUYER_PERSONA;
        val.Regimen_SS__c = 'Funcionario - Clases Pasivas;RETA;Régimen del Mar';
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        docTyp.Type__c = DocumentTypificationTriggerHelper.PAYROLLS_DOCUMENT_TYPIFICATION;
        docTyp.LastPayroll__c = true;
        update docTyp;
        
        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_MauricioBlock1_Unemployed() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];

        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK1_STAGE;
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MAURICIO_BUYER_PERSONA;
        val.Regimen_SS__c = 'Funcionario - Clases Pasivas;RETA;Régimen del Mar';
        update val;

        LaborSituationDetail__c laboralSituation = [SELECT Id, Type__c FROM LaborSituationDetail__c LIMIT 1];
        laboralSituation.Type__c = DocumentTypificationTriggerHelper.UNEMPLOYED_LABORAL_SITUATION_TYPE;
        update laboralSituation;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        docTyp.Type__c = DocumentTypificationTriggerHelper.PAYROLLS_DOCUMENT_TYPIFICATION;
        update docTyp;
        
        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_MontseBlock1() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK1_STAGE;
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MONTSE_BUYER_PERSONA;
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        update docTyp;
        
        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_MartaBlock1() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK1_STAGE;
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MARTA_BUYER_PERSONA;
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        update docTyp;
        
        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_MiguelBlock1() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK1_STAGE;
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MIGUEL_BUYER_PERSONA;
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        update docTyp;
        
        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_AnotonioBlock2() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK2_STAGE;
        val.Regimen_SS__c = 'Funcionario - Clases Pasivas;RETA;Régimen del Mar';
        val.HasDependency__c = true;
        val.HasDisability__c = true;
        val.HasLifeInsurance__c = true;
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        
        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_MauricioBlock2() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK2_STAGE;
        val.Regimen_SS__c = 'Funcionario - Clases Pasivas;RETA;Régimen del Mar';
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MAURICIO_BUYER_PERSONA;
        val.HasDependency__c = true;
        val.HasDisability__c = true;
        val.HasLifeInsurance__c = true;
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        update docTyp;

        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_PabloBlock2() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK2_STAGE;
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.PABLO_BUYER_PERSONA;
        val.HasDependency__c = true;
        val.HasDisability__c = true;
        val.HasLifeInsurance__c = true;
        update val;

        INSSResolution__c inss = [SELECT Id, WorkedAfterPension__c FROM INSSResolution__c LIMIT 1];
        inss.WorkedAfterPension__c = true;
        update inss;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        update docTyp;

        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_MartaBlock2() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK2_STAGE;
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MARTA_BUYER_PERSONA;
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        update docTyp;

        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_MiguelBlock2() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK2_STAGE;
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.MIGUEL_BUYER_PERSONA;
        val.Incapacity__c = true;
        val.DeathCertificate__c = true;
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        update docTyp;

        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_EncarnaBlock2() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK2_STAGE;
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.ENCARNA_BUYER_PERSONA;
        val.Incapacity__c = true;
        val.DeathCertificate__c = true;
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Status__c =: DocumentTypificationTriggerHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION WITH USER_MODE LIMIT 1];
        docTyp.Status__c = DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION;
        update docTyp;

        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void checkValidatedDocumentsTest_Block3() {

        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        val.Stage__c = DocumentTypificationTriggerHelper.VALORACION_BLOCK3_STAGE;
        val.BuyerPersona__c = DocumentTypificationTriggerHelper.ANTONIO_BUYER_PERSONA;
        update val;

        DocumentTypification__c docTyp = [SELECT Id, Status__c FROM DocumentTypification__c LIMIT 1];
        docTyp.Type__c = DocumentTypificationTriggerHelper.MEDICAL_REPORT_DOCUMENT_TYPIFICATION;
        docTyp.ReportType__c = DocumentTypificationTriggerHelper.ASSISTANCE_REPORT_TYPE;
        update docTyp;

        Test.startTest();
        update docTyp;
        Test.stopTest();
    }

    @isTest
    static void getAllRequiredDocumentsTest_AnotonioBlock1_LeaveSick() {

        Valoracion__c val = [SELECT Id, Regimen_SS__c, BuyerPersona__c, PermanentIncapacityDocument__c, HasDisability__c, HasDependency__c, HasLifeInsurance__c FROM Valoracion__c LIMIT 1];
        val.Regimen_SS__c = 'Funcionario - Clases Pasivas;RETA;Régimen del Mar';
        update val;

        DocumentTypificationTriggerHelper.ValorationDocuments docs = new DocumentTypificationTriggerHelper.ValorationDocuments();

        Test.startTest();
        docs = DocumentTypificationTriggerHelper.getAllRequiredDocuments(val);
        Test.stopTest();
    }
}