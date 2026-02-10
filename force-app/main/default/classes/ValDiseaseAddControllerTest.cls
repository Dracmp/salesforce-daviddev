@IsTest
private with sharing class ValDiseaseAddControllerTest {
    
    @TestSetup
    static void makeData(){
        
        Account acct = new Account(
            FirstName = 'Testing',
            LastName = 'Person Account',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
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
            Stage__c = 'Bloque 1'
        );
        insert val;
    }


    @isTest
    static void addDiseaseTest_DiseaseExists() {

        Disease__c disease = new Disease__c(
            Name = 'Testing Disease'
        );
        insert disease;

        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDiseaseAddController.addDisease(lstVals[0].Id, disease.Name);
        Test.stopTest();

        List<DiseaseDetail__c> lstDiseaseDetails = [SELECT Id FROM DiseaseDetail__c WHERE Disease__c = :disease.Id];
        List<DiseaseDetail__c> lstValorationDiseaseDetails = [SELECT Id FROM DiseaseDetail__c WHERE Valoracion__c = :lstVals[0].Id];

        Assert.isTrue(!lstDiseaseDetails.isEmpty(), 'No disease detail record was created for the disease.');
        Assert.isTrue(!lstValorationDiseaseDetails.isEmpty(), 'No disease detail record was created for the valoration.');
    }


    @isTest
    static void addDiseaseTest_DiseaseDontExist() {

        List<Valoracion__c> lstVals = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValDiseaseAddController.addDisease(lstVals[0].Id, 'Second Testing Disease');
        Test.stopTest();

        List<Disease__c> lstDisease = [SELECT Id FROM Disease__c LIMIT 1];
        List<DiseaseDetail__c> lstValorationDiseaseDetails = [SELECT Id FROM DiseaseDetail__c WHERE Valoracion__c = :lstVals[0].Id];

        Assert.isTrue(!lstDisease.isEmpty(), 'No disease record was created.');
        Assert.isTrue(!lstValorationDiseaseDetails.isEmpty(), 'No disease detail record was created for the valoration.');
    }
}