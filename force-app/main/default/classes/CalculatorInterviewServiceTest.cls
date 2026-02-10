@isTest
private class CalculatorInterviewServiceTest {  
    @testSetup
    static void setup() {
        CalculatorInterview__c interview = new CalculatorInterview__c();
        insert interview;
    }

    @isTest
    static void getProvinciasTest() {
        System.AssertNotEquals(0, CalculatorInterviewService.getProvincias().size());
    }

    @isTest
    static void getPorcentajeAplicablePorPeriodoTest() {
        System.AssertEquals(
            CalculatorInterviewService.getPorcentajeAplicablePorPeriodo(null).size(),
            CalculatorInterviewService.getPorcentajeAplicablePorPeriodo(System.today().year()).size()
        );
    }

    @isTest
    static void getPlazoTest() {
        Test.setMock(HttpCalloutMock.class, new WorkingDaysServiceMock());
        Test.startTest();
            for (Integer i = 1; i < 54; i++) {
                CalculatorInterviewService.getPlazo(System.today(), String.valueOf(i).leftPad(2,'0'));
            }
        Test.stopTest();
    }

    @isTest
    static void validatePhoneLegacyTest() {
        Test.startTest();
            System.assert(!CalculatorInterviewService.validatePhoneLegacy(null));
        Test.stopTest();
    }

    @isTest
    static void validateEmailTest() {
        Test.startTest();
            Test.setMock(HttpCalloutMock.class, new NeutrinoApiServiceMock());
            System.assert(CalculatorInterviewService.validateEmail('test@gmail.com').valid);
        Test.stopTest();
    }

    @isTest
    static void validatePhoneTest() {
        Test.startTest();
            Test.setMock(HttpCalloutMock.class, new NeutrinoApiServiceMock());
            System.assert(CalculatorInterviewService.validatePhone('659784512').valid);
        Test.stopTest();
    }

    @isTest
    static void getCuantiasMaxTest() {
        System.AssertNotEquals(0, CalculatorInterviewService.getCuantiasMax().size());
    }

    @isTest
    static void getCuantiasMinTest() {
        System.AssertNotEquals(0, CalculatorInterviewService.getCuantiasMin().size());
    }

    @isTest
    static void getDaysFromTodayTest() {
        System.AssertNotEquals(System.today(), CalculatorInterviewService.getDaysFromToday(1));
    }

    @isTest
    static void getAsesorTest() {
        List<CalculatorInterview__c> interviews = [SELECT Id FROM CalculatorInterview__c LIMIT 1];
        System.AssertEquals(null, CalculatorInterviewService.getAsesor(interviews[0].Id).Id);
    }
    
    @isTest
    static void getCadencesTest() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity', 
            CloseDate = Date.today(), 
            StageName = 'Prospecting',
            RecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Valoracion' LIMIT 1].Id
        );
        insert opp;
    
        CalculatorInterview__c interview = new CalculatorInterview__c(OpportunityId__c = opp.Id);
        insert interview;
    
        List<ActionCadenceTracker> cadences = CalculatorInterviewService.getCadences(interview.Id);
        System.assertNotEquals(null, cadences, 'La lista de cadencias no debería ser nula');
    }
    
    @isTest
    static void getOpportunityTest() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opp', 
            CloseDate = Date.today().addDays(10), 
            StageName = 'Prospecting', 
            RecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Valoracion' LIMIT 1].Id
        );
        insert opp;
        CalculatorInterview__c interview = new CalculatorInterview__c(OpportunityId__c = opp.Id);
        insert interview;
    
        List<Opportunity> oppList = CalculatorInterviewService.getOpportunity(interview.Id);
        System.assertEquals(1, oppList.size(), 'Debe retornar una oportunidad');
    }
    
    @isTest
    static void updateInterviewTest() {
        CalculatorInterview__c ci = new CalculatorInterview__c(Nombre__c = 'Initial');
        insert ci;
        ci.Nombre__c = 'Updated';
    
        Test.startTest();
            CalculatorInterviewService.updateInterview(ci);
        Test.stopTest();
    
        CalculatorInterview__c updatedCI = [SELECT Nombre__c FROM CalculatorInterview__c WHERE Id = :ci.Id];
        System.assertEquals('Updated', updatedCI.Nombre__c, 'El campo Nombre__c debería haberse actualizado');
    }
    
    @isTest
    static void updateBuyerPersonaInfoTest() {
        CalculatorInterview__c ci = new CalculatorInterview__c(Nombre__c = 'Initial');
        insert ci;
        ci.Nombre__c = 'UpdatedInfo';
    
        Test.startTest();
            CalculatorInterviewService.updateBuyerPersonaInfo(ci);
        Test.stopTest();
    
        CalculatorInterview__c updatedCI = [SELECT Nombre__c FROM CalculatorInterview__c WHERE Id = :ci.Id];
        System.assertEquals('UpdatedInfo', updatedCI.Nombre__c, 'El campo Nombre__c debería haberse actualizado en updateBuyerPersonaInfo');
    }
    
    @isTest
    static void declinedAssesmentActionsTest() {
        Opportunity opp = new Opportunity(
            Name = 'Decline Test Opp', 
            CloseDate = Date.today().addDays(15), 
            StageName = 'Prospecting',
            RecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Valoracion' LIMIT 1].Id
        );
        insert opp;
    
        CalculatorInterview__c ci = new CalculatorInterview__c(
            OpportunityId__c = opp.Id, 
            Plazo__c = Date.today().addDays(20)
        );
        insert ci;
    
        Test.startTest();
            CalculatorInterviewService.declinedAssesmentActions(ci.Id);
        Test.stopTest();
    
        Opportunity updatedOpp = [SELECT StageName, Loss_Reason__c, CloseDate, FinePlazo__c FROM Opportunity WHERE Id = :opp.Id];
        System.assertEquals('Closed Lost', updatedOpp.StageName, 'El StageName debería ser Closed Lost');
    }
    
    @isTest
    static void createAccountFromInterviewTest() {
        CalculatorInterview__c ci = new CalculatorInterview__c(
            Nombre__c = 'Test',
            Apellidos__c = 'User',
            Email__c = 'test.user@example.com',
            FechaNacimiento__c = Date.newInstance(1990, 1, 1),
            Profesion__c = 'Engineer',
            Telefono__c = '123456789',
            Provincia__c = '08', 
            SituacionLaboral__c = '02',
            RegimenCotizado__c = '01',
            BuyerPersona__c = '01'
        );
        insert ci;
    
        Test.startTest();
            Account acc = CalculatorInterviewService.createAccountFromInterview(ci);
        Test.stopTest();
    
        System.assertNotEquals(null, acc.Id, 'La cuenta debe haberse creado');

    }
    
    @isTest
    static void createOpportunityFromInterviewTest() {
        CalculatorInterview__c ci = new CalculatorInterview__c(
            BuyerPersona__c = '01',
            Apellidos__c = 'User',
            Contingencia__c = '01',
            RegimenCotizado__c = '01',
            AnyosCotizados__c = 10,
            AnyosCotizadosUltimosDiez__c = 5,
            SalarioBrutoUtimoAnyo__c = 50000,
            FechaBajaMedica__c = Date.today().addDays(-10),
            BaseReguladora__c = 2000,
            Nombre__c = 'Test',
            Email__c = 'test.user@example.com'
        );
        insert ci;
    
        Test.startTest();
            Opportunity opp = CalculatorInterviewService.createOpportunityFromInterview(ci);
        Test.stopTest();
    
        System.assertNotEquals(null, opp.Id, 'La oportunidad debe haberse creado');

    }
    
        @isTest
    static void createOpportunityFromInterview08Test() {
        CalculatorInterview__c ci = new CalculatorInterview__c(
            BuyerPersona__c = '08',
            Apellidos__c = 'User',
            Contingencia__c = '01',
            RegimenCotizado__c = '01',
            AnyosCotizados__c = 10,
            AnyosCotizadosUltimosDiez__c = 5,
            SalarioBrutoUtimoAnyo__c = 50000,
            FechaBajaMedica__c = Date.today().addDays(-10),
            BaseReguladora__c = 2000,
            Nombre__c = 'Test',
            Email__c = 'test.user@example.com'
        );
        insert ci;
    
        Test.startTest();
            Opportunity opp = CalculatorInterviewService.createOpportunityFromInterview(ci);
        Test.stopTest();
    
        System.assertNotEquals(null, opp.Id, 'La oportunidad debe haberse creado');

    }
}