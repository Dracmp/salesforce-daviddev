@IsTest
private class NewClientOpportunityControllerTest {
    
    @TestSetup
    static void setupTestData() {
        // Crear un registro Disease__c
        Disease__c disease = new Disease__c(Name = 'Test Disease');
        insert disease;
        
        // Crear datos de prueba necesarios
        Account account = new Account(Name = 'Test Account');
        insert account;
        
        Opportunity opportunity = new Opportunity(
            Name = 'Test Opportunity',
        AccountId = account.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(30)
            );
        insert opportunity;
        
        Valoracion__c valoration = new Valoracion__c(
            Name = 'Test Valoration',
        Opportunity__c = opportunity.Id,
        NotificationDate__c = Date.today(),
        EndDate__c = Date.today().addDays(30)
            );
        insert valoration;
        
        DiseaseDetail__c diseaseDetail = new DiseaseDetail__c(
            Name = 'Test Disease Detail',
        Account__c = account.Id,
        Opportunity__c = opportunity.Id,
        Valoracion__c = valoration.Id,
        Disease__c = disease.Id
            );
        insert diseaseDetail;
        
        LaborSituationDetail__c laborSituation = new LaborSituationDetail__c(
            Cliente__c = account.Id,
        Valoracion__c = valoration.Id,
        Name = 'Test Labor Situation',
        Active__c = true
            );
        insert laborSituation;
    }
    
    @IsTest
    static void testGetAccountByEmail() {
        Test.startTest();
        List<Account> accounts = NewClientOpportunityController.getAccountByEmail('test@test.com');
        Test.stopTest();
        
        System.assert(accounts != null, 'Debe devolver una lista de cuentas.');
        System.assertEquals(0, accounts.size(), 'No deben devolverse cuentas para un email no existente.');
    }
    
    @IsTest
    static void testGetOpportunitiesWithValoration() {
        Id accountId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;
        
        Test.startTest();
        Map<String, Object> result = NewClientOpportunityController.getOpportunitiesWithValoration(accountId);
        Test.stopTest();
        
        System.assert(result != null, 'Debe devolver un mapa con resultados');
        System.assert(result.containsKey('opportunities'), 'El mapa debe contener la clave opportunities');
        System.assert(result.containsKey('valoracionMap'), 'El mapa debe contener la clave valoracionMap');
        
        List<Opportunity> opportunities = (List<Opportunity>)result.get('opportunities');
        Map<Id, Map<String, String>> valoracionMap = (Map<Id, Map<String, String>>)result.get('valoracionMap');
        
        System.assertEquals(1, opportunities.size(), 'Debe devolver una oportunidad asociada');
    }
    
    @IsTest
    static void testGetOpportunitiesWithoutValoration() {
        Id accountId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;
        
        Test.startTest();
        List<Opportunity> opportunities = NewClientOpportunityController.getOpportunitiesWithoutValoration(accountId);
        Test.stopTest();
        
        System.assert(opportunities != null, 'Debe devolver una lista de oportunidades');
    }
    
    @IsTest
    static void testGetSSTypePicklistValues() {
        Test.startTest();
        List<Map<String, String>> picklistValues = NewClientOpportunityController.getSSTypePicklistValues();
        Test.stopTest();
        
        System.assert(picklistValues != null, 'Debe devolver una lista de valores de picklist.');
        System.assert(picklistValues.size() > 0, 'Debe devolver al menos un valor de picklist.');
    }
    
    @IsTest
    static void testCreateDisease() {
        NewClientOpportunityController.DiseaseDetailDTO dto = new NewClientOpportunityController.DiseaseDetailDTO();
        dto.mainDiseaseId = [SELECT Id FROM Disease__c LIMIT 1].Id;
        dto.accountId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;
        dto.oppId = [SELECT Id FROM Opportunity WHERE Name = 'Test Opportunity' LIMIT 1].Id;
        dto.valorationId = [SELECT Id FROM Valoracion__c LIMIT 1].Id;
        
        Test.startTest();
        Map<String, Object> result = NewClientOpportunityController.createDisease(dto);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'Debe crearse el detalle de la enfermedad con éxito.');
        System.assert(result.containsKey('diseaseDetailId'), 'Debe incluir el ID del detalle de la enfermedad.');
    }
    
    @IsTest
    static void testCreateInssResolution() {
        NewClientOpportunityController.InssResolutionDTO dto = new NewClientOpportunityController.InssResolutionDTO();
        dto.notificationDate = Date.today();
        dto.endDate = Date.today().addDays(30);
        dto.resolutionDate = Date.today().addDays(10);
        dto.workedAfterPension = true;
        dto.laborSituationId = [SELECT Id FROM LaborSituationDetail__c LIMIT 1].Id;
        dto.mainDiseaseDetailId = [SELECT Id FROM DiseaseDetail__c LIMIT 1].Id;
        dto.valorationId = [SELECT Id FROM Valoracion__c LIMIT 1].Id;
        
        Test.startTest();
        Map<String, Object> result = NewClientOpportunityController.createInssResolution(dto);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'Debe crearse la resolución del INSS con éxito.');
        System.assert(result.containsKey('inssResolutionId'), 'Debe incluir el ID de la resolución del INSS.');
    }
    
    @IsTest
    static void testCreateValoration() {
        NewClientOpportunityController.ValorationDTO dto = new NewClientOpportunityController.ValorationDTO();
        dto.oppId = [SELECT Id FROM Opportunity WHERE Name = 'Test Opportunity' LIMIT 1].Id;
        dto.name = 'Test Valoration';
        dto.endDate = Date.today().addDays(30);
        dto.notificationDate = Date.today();
        dto.profession = 'Engineer';
        dto.clientEmail = 'fake@mail.com';
        dto.currentUserDivision = 'G';
        dto.ipActualGrade = 'IPT';
        dto.ipLastGrade = 'IPT';
        dto.buyerPersona = 'persona_16';
        dto.regimen = new List<String>{ 'RETA' };
        dto.contactId = fflib_IdGenerator.generate(Contact.sObjectType);
        
        Test.startTest();
        Map<String, Object> result = NewClientOpportunityController.createValoration(dto);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'Debe crearse la valoración con éxito.');
        System.assert(result.containsKey('valorationId'), 'Debe incluir el ID de la valoración.');
    }
    
    @IsTest
    static void testUpdateClosedOpportunity() {
        Opportunity opportunity = [SELECT Id FROM Opportunity WHERE Name = 'Test Opportunity' LIMIT 1];
        
        NewClientOpportunityController.OpportunityDTO dto = new NewClientOpportunityController.OpportunityDTO();
        dto.name = 'Updated Opportunity';
        dto.inPersonBooking = false;
        dto.buyerPersona = '16';
        dto.ipActualGrade = 'Media';
        dto.ipLastGrade = 'Baja';
        dto.oldValorationId = null;
        
        Test.startTest();
        Map<String, Object> result = NewClientOpportunityController.updateClosedOpportunity(opportunity.Id, dto);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'Debe actualizarse la oportunidad con éxito.');
    }
    
    @IsTest
    static void testCreateLaborSituationDetail() {
        NewClientOpportunityController.LaborDetailDTO dto = new NewClientOpportunityController.LaborDetailDTO();
        dto.accountId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;
        dto.valorationId = [SELECT Id FROM Valoracion__c LIMIT 1].Id;
        dto.initialDate = Date.today();
        dto.name = 'Test Labor Situation';
        dto.description = 'Test Description';
        dto.active = true;
        
        Test.startTest();
        Map<String, Object> result = NewClientOpportunityController.createLaborSituationDetail(dto);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'Debe crearse el detalle de la situación laboral con éxito.');
        System.assert(result.containsKey('laborSituationId'), 'Debe incluir el ID del detalle de la situación laboral.');
    }
    
    @IsTest
    static void testCreateNewOpportunity() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        
        NewClientOpportunityController.OpportunityDTO dto = new NewClientOpportunityController.OpportunityDTO();
        dto.name = 'Test Opportunity';
        dto.accountId = testAccount.Id;
        dto.sstype = new List<String>{'01'};
        dto.buyerPersona = '16';
        dto.inPersonBooking = false;
        dto.ipActualGrade = 'Media';
        dto.ipLastGrade = 'Baja';
        dto.Profession = 'Dev';
        dto.service = '01';
        dto.source = '03';

        Test.startTest();
        Map<String, Object> result = NewClientOpportunityController.createNewOpportunity(dto);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'La oportunidad debe crearse con éxito');        
    }

    @IsTest
    static void testSetAccountFields() {
        NewClientOpportunityController.AccountDTO dto = new NewClientOpportunityController.AccountDTO();        
        Account testAccount = [SELECT Id,BuyerPersona__pc,Profession__pc,WorkSituation__pc,LeadScoringYearsCotizados__pc,LeadScoringYearsLast10__pc,R_gimen_SS__c
                            FROM Account WHERE Name = 'Test Account' LIMIT 1];     
        
        dto.accountId                   = testAccount.Id;
        dto.BuyerPersona                = testAccount.BuyerPersona__pc;
        dto.Profession                  = testAccount.Profession__pc;
        dto.WorkSituation               = testAccount.WorkSituation__pc; 
        dto.LeadScoringYearsCotizados   = testAccount.LeadScoringYearsCotizados__pc;  
        dto.LeadScoringYearsLast10      = testAccount.LeadScoringYearsLast10__pc; 
        dto.Regimen                     = new List<String>{ testAccount.R_gimen_SS__c };                
        
        Test.startTest();
        Map<String, Object> result = NewClientOpportunityController.setAccountFields(dto);
        Test.stopTest();
        
        System.assert(result.containsKey('success'), 'Deben setearse los campos de la cuenta.');
    }

}