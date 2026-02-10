@isTest
private class FormIncapacidadPermanenteControllerTest {

    @testSetup
    static void setup() { 
         Lead lead = new Lead(
                FirstName='LeadService', LastName='Test1', Phone='6725640539',
                Email='leadservice@test.com', Status= 'New'            
            );
        insert lead; 
        
        Account account = new Account(
            FirstName       = 'Form',
            LastName        = 'Incapacidad',
            PersonBirthdate = System.today().addYears(-33),
            PersonEmail     = 'formincapacidad@test.com',
            RecordTypeId    = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
            );
        insert account; 

           
        Account account2 = new Account(
            FirstName       = 'Form',
            LastName        = 'Incapacidad 2',
            PersonBirthdate = System.today().addYears(-33),
            PersonEmail     = 'formincapacidad2@test.com',
            Phone           = '+34666778899',
            RecordTypeId    = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
            );
        insert account2; 

        Opportunity opp = new Opportunity(Name = 'Test', StageName= 'Closed Lost', CloseDate = Date.newInstance(2016, 12, 9));
        insert opp;
        
        Valoracion__c valoracion = new Valoracion__c(Name = 'Test');
        insert valoracion;
    }

    @isTest
    static void testAddWorkingDays() {
        Test.setMock(HttpCalloutMock.class, new WorkingDaysServiceMock());
        
        Test.startTest();
            Date calculated = FormIncapacidadPermanenteController.addWorkingDays('Barcelona', Date.today(), 5);
        Test.stopTest();        
    }
    
    @isTest
    static void testUpdateLead(){
        String searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 

        Test.startTest();
            Map<String, Object> result = FormIncapacidadPermanenteController.updateLead('{"SituacionLaboral": "01", "RegimenCotizado": "01", "leadId": "'+searchLead+'", "Cualifica": true}');
        Test.stopTest();

        System.assertEquals(true, result.containsKey('success'), 'testUpdateLead El Lead se ha actualizado correctamente.');
    }

    @isTest
    static void testRedirectPageLead(){
        String searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 

        Test.startTest();
            String page = FormIncapacidadPermanenteController.redirectPageLead(searchLead);
        Test.stopTest();

        System.assert(page!=null, 'testRedirectPageLead ok.');
    }

    @isTest
    static void testCreateLabor() {
        LaborSituationDetail__c labor = new LaborSituationDetail__c(Type__c = 'Alta');
        
        Test.startTest();
            Map<String, Object> result = FormIncapacidadPermanenteController.createLabor(labor);
        Test.stopTest();
        
        System.assertEquals(true, result.containsKey('success'), 'createLabor Se debe haber insertado la Situación Laboral.');
    }

    @isTest
    static void testCreateValoracion() {
        Valoracion__c val = new Valoracion__c(Name = 'Mi Valoración de Prueba');
        
        Test.startTest();
            Map<String, Object> result =  FormIncapacidadPermanenteController.createValoracion(val);
        Test.stopTest();
        
        System.assertEquals(true, result.containsKey('success'), 'testCreateValoracion Se debe haber insertado la Valoración.');
    }

    @isTest
    static void checkValorationTest() {
        Id accId = [SELECT Id FROM Account WHERE LastName = 'Incapacidad' LIMIT 1].Id;

        Test.startTest();
            FormIncapacidadPermanenteController.checkValoration( accId, '' );
        Test.stopTest();
    } 
    
    @isTest
    static void checkAccountTest() {
        Account acc = [SELECT Id,PersonEmail,Phone FROM Account WHERE LastName = 'Incapacidad' LIMIT 1];

        Test.startTest();
            FormIncapacidadPermanenteController.checkAccount(acc);
        Test.stopTest();
    }

     @isTest
    static void checkAccountTest2() {
        Account acc = [SELECT Id,PersonEmail,Phone FROM Account WHERE LastName = 'Incapacidad 2' LIMIT 1];

        Test.startTest();
            FormIncapacidadPermanenteController.checkAccount(acc);
        Test.stopTest();
    }

    @isTest
    static void testUpdateOpportunityValoration() {
        Id oppId = [SELECT Id FROM Opportunity WHERE Name = 'Test' LIMIT 1].Id;
        Id valId = [SELECT Id FROM Valoracion__c WHERE Name = 'Test' LIMIT 1].Id;

        Test.startTest();
            FormIncapacidadPermanenteController.updateOpportunityValoration(oppId, valId);
        Test.stopTest();
    }

       
    @isTest
    static void testUpsertOpportunity() {
        Id accId = [SELECT Id FROM Account WHERE LastName = 'Incapacidad' LIMIT 1].Id;        
      
        Opportunity newOppDirect = new Opportunity(
            AccountId = accId,
            BuyerPersona__c = 'persona_01', 
            Name = 'TestUpsertOppDirect'
        );
        
        Test.startTest();
            Id oppDirectId = FormIncapacidadPermanenteController.upsertOpportunity(newOppDirect);
        Test.stopTest();
        
        Opportunity insertedOppDirect = [
            SELECT Id, RecordType.DeveloperName, Name
            FROM Opportunity
            WHERE Id = :oppDirectId
        ];
        System.assertEquals('Valoracion', insertedOppDirect.RecordType.DeveloperName, 'Debe ser recordtype "Valoracion".');
    }

}