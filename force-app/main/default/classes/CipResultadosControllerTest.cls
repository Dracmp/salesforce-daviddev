@isTest
public class CipResultadosControllerTest {
    
    @testSetup
    static void setupTestData() {
        // 1. Crear una cuenta
        Account acc = new Account(
            FirstName = 'Test',
        LastName = 'Account',
        PersonEmail = 'account@example.com'
            );
        insert acc;
        
        // 2. Crear una oportunidad asociada a la cuenta
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
        AccountId = acc.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10)
            );
        insert opp;
        
        CalculatorInterview__c ci = new CalculatorInterview__c(
            SituacionLaboral__c = '01',
        OpportunityId__c = opp.Id,
        AccountId__c = acc.Id,
        ResultadoIpt__c = 1500.00,
        ResultadoIpa__c = 1800.00,
        ResultadoGi__c = 2000.00,
        BuyerPersona__c = '01',
        BaseReguladora__c = 1200.00,
        RegimenCotizado__c = '01'
            );
        insert ci;
        
        Disease__c disease = new Disease__c(Name ='Test');
        insert disease;
        
        DiseaseDetail__c diseaseDetail = new DiseaseDetail__c(
            Name = 'Test Disease',
        Disease__c = disease.Id,
        Respuestas_Calculadora__c = ci.Id
            );
        insert diseaseDetail;
        
        LaborSituationDetail__c laborDetail = new LaborSituationDetail__c(
            Name = 'Test Labor Situation',
        Respuestas_Calculadora__c = ci.Id,
        Active__c = true
            );
        insert laborDetail;
    }
    
    @isTest
    static void testGetValorationUrl_Prod() {
        CalculatorInterview__c ci = [SELECT Id, Nombre__c, AccountId__c, OpportunityId__c, SituacionLaboral__c, ResultadoIpt__c,RegimenCotizado__c, ResultadoIpa__c, ResultadoGi__c, BuyerPersona__c, BaseReguladora__c FROM CalculatorInterview__c LIMIT 1];
        Valoracion__c val = new Valoracion__c(Name = 'Test',
        Opportunity__c = ci.OpportunityId__c,
        Stage__c = 'Sin Iniciar'
            );
        insert val;
        
        PageReference pr = new PageReference('https://miempresa.sandbox.lightning.force.com/');
        Test.setCurrentPageReference(pr);
        
        Test.startTest();
        Map<String, Object> result = CipResultadosController.getValorationUrl(val.Id);
        Test.stopTest();
        
        System.assertEquals(true, result.containsKey('success'), 'Debe contener clave "success".');
    }
    
    @isTest
    static void testCreateValorationFromCalculatorInterview_Success() {
        
        CalculatorInterview__c ci = [SELECT Id, Nombre__c, AccountId__c, OpportunityId__c, SituacionLaboral__c, ResultadoIpt__c,RegimenCotizado__c, ResultadoIpa__c, ResultadoGi__c, BuyerPersona__c, BaseReguladora__c,Profesion__c FROM CalculatorInterview__c LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = CipResultadosController.createValorationFromCalculatorInterview(ci);
        Test.stopTest();
        
        System.assert(result.containsKey('success'), 'El resultado debe contener la clave success.');
    }
    
    @isTest
    static void testFindDuplicatePhone_NoOpportunity() {
        
        Account acc = new Account(
            FirstName = 'Test',
        LastName = 'PhoneNoOpp',
        Phone = '5557654321',
        PersonEmail = 'nopportunity@example.com'
            );
        insert acc;
        
        Id [] fixedSearchResults= new Id[1];
        fixedSearchResults[0] = acc.Id;
        Test.setFixedSearchResults(fixedSearchResults);
        
        Test.startTest();
        Map<String, Object> result = CipResultadosController.findDuplicatePhone('5557654321');
        Test.stopTest();
        
        System.assertEquals(true, result.get('found'), 'Debe encontrar duplicado al existir la cuenta.');
    }
    
    @isTest
    static void testFindDuplicatePhone_WithOpportunity() {
        Account acc = new Account(
            FirstName = 'Test',
        LastName = 'PhoneWithOpp',
        Phone = '5557654321',
        PersonEmail = 'withopp@example.com'
            );
        insert acc;
        
        Valoracion__c val = new Valoracion__c(
            Name = 'Val Test'
            );
        insert val;
        
        Opportunity opp = new Opportunity(
            Name = 'Opp for Phone',
        AccountId = acc.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10),
        Valoration__c = val.Id
            );
        insert opp;
        
        Id [] fixedSearchResults= new Id[1];
        fixedSearchResults[0] = acc.Id;
        Test.setFixedSearchResults(fixedSearchResults);
        
        
        Test.startTest();
        Map<String, Object> result = CipResultadosController.findDuplicatePhone('5557654321');
        Test.stopTest();
        System.assertEquals(true, result.get('found'), 'Debe encontrar duplicado al existir la cuenta y oportunidad.');
    }

    @isTest
    static void updateAccountFromInterviewTest() {
        CalculatorInterview__c ci = [SELECT Id, Nombre__c, AccountId__c, Telefono__c, Email__c FROM CalculatorInterview__c LIMIT 1];

        Test.startTest();
        CipResultadosController.updateAccountFromInterview(ci,true);
        Test.stopTest();    
    }

    @isTest
    static void createLaborSituationDetailTest() {
        CalculatorInterview__c ci = [SELECT Id, Contingencia__c FROM CalculatorInterview__c LIMIT 1];

        Test.startTest();
        CipResultadosController.createLaborSituationDetail(ci);
        Test.stopTest();    
    }
}