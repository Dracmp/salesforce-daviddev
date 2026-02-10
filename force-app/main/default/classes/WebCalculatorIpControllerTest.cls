@isTest
private class WebCalculatorIpControllerTest {

    @testSetup
    static void setup() {
        Account acc = new Account(
            FirstName = 'Test 1',
            LastName = 'Web 1',
            Phone = '5557654322',
            PersonEmail = 'webcalculator@campanyabogados.com'
        );
        insert acc;
        Account acc2 = new Account(
            FirstName = 'Test',
            LastName = 'Web',
            Phone = '5557654321',
            PersonEmail = 'webcalculator2@campanyabogados.com'
        );
        insert acc2;
        
        Valoracion__c val = new Valoracion__c(
        	Name = 'Test');        
        insert val; 
        Valoracion__c valForm = new Valoracion__c(
        	Name = 'Test Form');        
        insert valForm;

        Opportunity opp = new Opportunity(
            Name = 'Test Web',
            AccountId = acc.Id,
            StageName = 'Prospecting', 
            Type = 'IP',
            CloseDate = Date.today().addDays(10),
            Valoration__c = val.id
        );
        insert opp;

        Lead lead = 
            new Lead(
                FirstName='LeadService', LastName='Test1',
                Email='leadservice@test.com', Status= 'New'            
            );
        insert lead;

         FormSubmission__c form = new FormSubmission__c(
            CurrentStep__c = 1,
            Name = 'Test Form'
        );
        insert form;

        Disease__c diseaseNotFound = new Disease__c(Name = 'Infecciosas');
        insert diseaseNotFound;
        Disease__c diseaseNotFound2 = new Disease__c(Name = 'Peligrosas');
        insert diseaseNotFound2;
    }

    @isTest
    static void testGetDaysFromToday() {
        Test.startTest();
            System.AssertNotEquals(System.today(), WebCalculatorIpController.getDaysFromToday(1));
        Test.stopTest();
    }

    @isTest
    static void testGetCuantiasMax() {
        Test.startTest();
            System.AssertNotEquals(0, WebCalculatorIpController.getCuantiasMax().size());
        Test.stopTest();
    }

    @isTest
    static void testGetCuantiasMin() {
        Test.startTest();
            System.AssertNotEquals(0, WebCalculatorIpController.getCuantiasMin().size());
        Test.stopTest();
    }

    @isTest
    static void testValidateEmail() {
        Test.startTest();
            Test.setMock(HttpCalloutMock.class, new NeutrinoApiServiceMock());
            System.assert(WebCalculatorIpController.validateEmail('test@campmanyabogados.com').valid);
        Test.stopTest();
    }

     @isTest
    static void testValidatePhone() {
        Test.startTest();
            Test.setMock(HttpCalloutMock.class, new NeutrinoApiServiceMock());
            System.assert(WebCalculatorIpController.validatePhone('659784512').valid);
        Test.stopTest();
    }

    @isTest
    static void testFindDuplicateEmail() {
        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.findDuplicateEmail('notfound@campanyabogados.com');
        Test.stopTest();
        System.assertEquals(false, result.get('found'), 'No se debe encontrar duplicado para email inexistente');
    }

    @isTest
    static void testFindDuplicateEmailWithOpp() {
        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.findDuplicateEmail('webcalculator@campanyabogados.com');
        Test.stopTest();
        System.assertEquals(true, result.get('found'), 'Debe encontrar duplicado para email existente con Oportunidad');
    }
    
    @isTest
    static void testGetPlazo() {
        Test.setMock(HttpCalloutMock.class, new WorkingDaysServiceMock());
        Test.startTest();
            for (Integer i = 1; i < 54; i++) {
                WebCalculatorIpController.getPlazo(System.today(), String.valueOf(i).leftPad(2,'0'));
            }
        Test.stopTest();
    }

    @isTest
    static void testCreateOpportunityAccountWeb() {
        Account acc = [SELECT Id FROM Account WHERE FirstName = 'Test 1'];
        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.createOpportunityAccountWeb(acc.Id, '{"ActualIPGrade": "IPT","BuyerPersona":"persona_1","AnyosCotizados": 1, "Apellidos": "Pepe"}', 'Calculadora IP');
        Test.stopTest();   
        
        System.assertEquals(true, result.get('success'), 'Debe crear bien la Oportunidad.');
    }

    @isTest
    static void testCreateValorationAccountWeb() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Test Web' LIMIT 1];
        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.createValorationAccountWeb(opp.Id, '{"AnyosCotizados": 1, "Apellidos": "Pepe"}', 'Calculadora IP');
        Test.stopTest();   
        
        System.assertEquals(true, result.get('success'), 'Debe crear bien la Valoración.');
    }

    @isTest
    static void testRelationOpportunityValorationAccountWeb() {
        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Form' LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Test Web' LIMIT 1];

        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.relationOpportunityValorationAccountWeb(opp.Id,val.Id);
        Test.stopTest();   
        
        System.assertEquals(true, result.get('success'), 'Debe actualizar bien la Oportunidad.');
    }

    @isTest
    static void testCreateDiseaseWeb() {
        Account acc = [SELECT Id FROM Account WHERE FirstName = 'Test 1'];
        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Form' LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Test Web' LIMIT 1];

        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.createDiseaseWeb(acc.Id,opp.Id,val.Id,'{"AnyosCotizados": 1, "Apellidos": "Pepe"}');
        Test.stopTest();   
        
        System.assertEquals(true, result.get('success'), 'Debe crear bien el Detalle de Enfermedad.');
    }

    @isTest
    static void testCreateLaborWeb() {
        Account acc = [SELECT Id FROM Account WHERE FirstName = 'Test 1'];
        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Form' LIMIT 1];

        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.createLaborWeb(acc.Id,val.Id,'{"AnyosCotizados": 1, "Apellidos": "Pepe"}');
        Test.stopTest();   
        
        System.assertEquals(true, result.get('success'), 'Debe crear bien el detalle de Situación Laboral.');
    }

    @isTest
    static void testCreateLeadFromWeb() {
        Disease__c disease = [SELECT Id,Name FROM Disease__c WHERE Name = 'Infecciosas' LIMIT 1];
        Disease__c disease2 = [SELECT Id,Name FROM Disease__c WHERE Name = 'Peligrosas' LIMIT 1];
        
        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.createLeadFromWeb('{"Provincia":"01","BuyerPersona":"persona_1", "OriginalIPGrade": "IPT","RegimenCotizado": "Régimen General", "SituacionLaboral": "Baja médica", "mainDiseaseId": "'+disease.Id+'", "mainDiseaseLabel": "'+disease.Name+'", "secondaryDiseases": [{"label": "'+disease2.Name+'", "value": "'+disease2.Id+'"}], "AnyosCotizados": 1, "Apellidos": "Pepe"}', 'Calculadora IP');
        Test.stopTest();    
        
        System.assertEquals(true, result.get('success'), 'Debe crear bien el Lead.');
    }  
    
    @isTest
    static void testCreateDiseaseLeadWeb() {
        Disease__c disease = [SELECT Id,Name FROM Disease__c WHERE Name = 'Infecciosas' LIMIT 1];
        Disease__c disease2 = [SELECT Id,Name FROM Disease__c WHERE Name = 'Peligrosas' LIMIT 1];
        String searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 

        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.createDiseaseLeadWeb('{"Provincia":"01","BuyerPersona":"persona_1", "OriginalIPGrade": "IPT","RegimenCotizado": "Régimen General", "SituacionLaboral": "Baja médica", "mainDiseaseId": "'+disease.Id+'", "mainDiseaseLabel": "'+disease.Name+'", "secondaryDiseases": [{"label": "'+disease2.Name+'", "value": "'+disease2.Id+'"}], "AnyosCotizados": 1, "Apellidos": "Pepe"}', searchLead);
        Test.stopTest();    
        
        System.assertEquals(true, result.get('success'), 'Debe crear bien el Lead.');
    } 

    @isTest
    static void testCreateLaborLeadWeb() {
        Disease__c disease = [SELECT Id,Name FROM Disease__c WHERE Name = 'Infecciosas' LIMIT 1];
        Disease__c disease2 = [SELECT Id,Name FROM Disease__c WHERE Name = 'Peligrosas' LIMIT 1];
        String searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 

        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.createLaborLeadWeb('{"Provincia":"01","BuyerPersona":"persona_1", "OriginalIPGrade": "IPT","RegimenCotizado": "Régimen General", "SituacionLaboral": "Baja médica", "mainDiseaseId": "'+disease.Id+'", "mainDiseaseLabel": "'+disease.Name+'", "secondaryDiseases": [{"label": "'+disease2.Name+'", "value": "'+disease2.Id+'"}], "AnyosCotizados": 1, "Apellidos": "Pepe"}', searchLead);
        Test.stopTest();    
        
        System.assertEquals(true, result.get('success'), 'Debe crear bien el Lead.');
    } 

    @isTest
    static void testGetValorationUrl() {
        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Test Form' LIMIT 1];
        
        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.getValorationUrl(val.Id);
        Test.stopTest();
        
        System.assertEquals(true, result.containsKey('success'), 'Get URL Debe contener clave "success".');
    }

    @isTest
    static void testGetProvincias() {
        Test.startTest();
            System.AssertNotEquals(0, WebCalculatorIpController.getProvincias().size());
        Test.stopTest();
    }

    @isTest
    static void testUpdateLeadRating(){
        String searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 

        Test.startTest();
            WebCalculatorIpController.updateLeadRating(searchLead, 'Hot');
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateLeadQuestions(){
        Id searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 

        Test.startTest();
            Map<String, Object> result = WebCalculatorIpController.updateLeadQuestions('{"leadId": "'+searchLead+'", "Cualifica": true}');
        Test.stopTest();

        System.assertEquals(true, result.containsKey('success'), 'El Lead se ha actualizado correctamente.');
    }

    @isTest
    static void testUpdateFormSubmission(){
        FormSubmission__c form = [SELECT Id FROM FormSubmission__c WHERE Name = 'Test Form' LIMIT 1];

        Test.startTest();
             WebCalculatorIpController.updateFormSubmission(form);
        Test.stopTest();
    }

    @isTest
    static void testCreateFormSubmission(){
        Test.startTest();
             WebCalculatorIpController.createFormSubmission(1, 'Calculadora');
        Test.stopTest();
    }

    @isTest
    static void testAsignLead(){
        Id searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 
        Test.startTest();
             WebCalculatorIpController.asignLead(searchLead);
        Test.stopTest();
    }
}