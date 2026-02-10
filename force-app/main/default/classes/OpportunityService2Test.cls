@isTest
private class OpportunityService2Test {

    private static OpportunityService2.OpportunityService2Interface opportunityService = new OpportunityService2.OpportunityService2Impl();

    @testSetup
    static void setup() {   
        List<Opportunity> opportunitys = new List<Opportunity>{
            new Opportunity(
                Name='Test Opportunity',StageName = 'Prospecting',
                CloseDate = Date.today()           
            )
        };
        insert opportunitys;
        List<Lead> leads = new List<Lead>{
            new Lead(
                FirstName='LeadService', LastName='Test1',
                Email='leadservice@test.com', Status= 'New'            
            )
        };
        insert leads;
        Account acc = new Account(Name = 'Test Opp');
        insert acc;
        Valoracion__c valoracion = new Valoracion__c(Name = 'Test Opp');
        insert valoracion;
    }

    @isTest
    static void testCreateOpportunityFromForm() {    
        Opportunity mockOpportunity = new Opportunity(
                Name = 'Test Opportunity',
                StageName = 'Prospecting',
                CloseDate = Date.today()
        );
        Test.startTest();        
            Map<String, Object> result = opportunityService.createOpportunityFromForm(mockOpportunity);
        Test.stopTest();        
        System.assertEquals(true, result.get('success'), 'El método testCreateOpportunityFromForm debe ejecutarse con éxito.');        
    }

    @isTest
    static void testCreateOpportunityFromFormError() {    
        Opportunity mockOpportunity = new Opportunity();
        Test.startTest();        
            Map<String, Object> result = opportunityService.createOpportunityFromForm(mockOpportunity);
        Test.stopTest();        
        System.assertNotEquals(true, result.get('success'), 'El método testCreateOpportunityFromForm debe ejecutarse con éxito.');        
    }

    @isTest
    static void testUpdateFieldsOpportunity() {
        Opportunity opportunity = [SELECT Id FROM Opportunity WHERE Name = 'Test Opportunity' LIMIT 1]; 
        Test.startTest();
            Map<String, Object> result = opportunityService.updateFieldsOpportunity(opportunity);
        Test.stopTest();
        System.assertEquals(true, result.get('success'), 'El método testUpdateFieldsOpportunity debe ejecutarse con éxito.');
    }
}