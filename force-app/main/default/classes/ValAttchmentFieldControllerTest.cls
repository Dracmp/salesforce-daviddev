@isTest
private class ValAttchmentFieldControllerTest {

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
    }

    @isTest
    static void updateFieldTest_Date() {

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

        Test.startTest();
        ValAttchmentFieldController.updateField(doc.Id, '2024-01-01', 'date', 'DocumentDate__c');
        Test.stopTest();

        DocumentTypification__c result = [SELECT DocumentDate__c FROM DocumentTypification__c WHERE Id = :doc.Id];

        Assert.isNotNull(result.DocumentDate__c, 'Response not received');
    }

    @isTest
    static void updateFieldTest_Checkbox() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValAttchmentFieldController.updateField(val.Id, 'true', 'checkbox', 'IncreasePensionSent__c');
        Test.stopTest();

        Valoracion__c result = [SELECT IncreasePensionSent__c FROM Valoracion__c WHERE Id = :val.Id];

        Assert.isTrue(result.IncreasePensionSent__c, 'Response not received');
    }

    @isTest
    static void updateFieldTest_Number() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValAttchmentFieldController.updateField(val.Id, '1', 'number', 'ChildrenNumber__c');
        Test.stopTest();

        Valoracion__c result = [SELECT ChildrenNumber__c FROM Valoracion__c WHERE Id = :val.Id];

        Assert.isNotNull(result.ChildrenNumber__c, 'Response not received');
    }

    @isTest
    static void updateFieldTest_Text() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValAttchmentFieldController.updateField(val.Id, ValStartDocumentsHelper.VALORACION_BLOCK1_STAGE, 'text', 'Stage__c');
        Test.stopTest();

        Valoracion__c result = [SELECT Stage__c FROM Valoracion__c WHERE Id = :val.Id];

        Assert.isNotNull(result.Stage__c, 'Response not received');
    }
}