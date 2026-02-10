@isTest
private class LeadServiceTest {

    private static LeadService.LeadServiceInterface service = new LeadService.LeadServiceImpl();

    @testSetup
    static void setup() {   
        List<Lead> leads = new List<Lead>{
            new Lead(
                FirstName='LeadService', LastName='Test1', Phone='+34654789011',
                Email='leadservice@test.com', Status= 'New'            
            )
        };
        insert leads;
    }

    @IsTest
    static void testGetLead() {
        String searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 
        Test.startTest();
            Lead lead = service.getLead(searchLead);
        Test.stopTest();
        System.assert(lead != null, 'Debe devolver un lead.');
    }

    @IsTest
    static void testFindDuplicatesByEmail() {        
        Map<String, Object> result = service.findDuplicatesByEmail('leadservice@test.com');
        Map<Id, Lead> leadMap = (Map<Id, Lead>) result.get('leads');
        System.assertEquals(1, leadMap.size(), 'Debe encontrarse exactamente 1 lead');
    }
    
    @IsTest
    static void testFindDuplicatesByPhone() {
        Map<String, Object> result = service.findDuplicatesByPhone('+34654789011');
        Map<Id, Lead> leadMap = (Map<Id, Lead>) result.get('leads');
        System.assertEquals(1, leadMap.size(), 'Debe encontrarse exactamente 1 cuenta');
    }

    @IsTest
    static void testCreateLead() {
        Lead newLead = 
            new Lead(
                FirstName='LeadService', LastName='Test1',
                Email='leadservice@test.com', Status= 'New'            
            );
        Test.startTest();
             Map<String, Object> leadMap = service.createLead(newLead);
        Test.stopTest();
        System.assertEquals(true, leadMap.get('success'), 'Debe devolver un lead.');
    }

    @IsTest
    static void testCreateLeadError() {
        Lead newLead = new Lead();
        Test.startTest();
             Map<String, Object> leadMap = service.createLead(newLead);
        Test.stopTest();
        System.assertNotEquals(true, leadMap.get('success'), 'Debe devolver un lead.');
    }

    @IsTest
    static void testUpdateLead() {
        Lead searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1]; 
        searchLead.Rating = 'Hot';
        
        Test.startTest();
             Map<String, Object> leadMap = service.updateLead(searchLead);
        Test.stopTest();

        System.assertEquals(true, leadMap.get('success'), 'Debe devolver un lead.');
    }

    @IsTest
    static void testLeadRoundRobin() {
        Lead searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1]; 
        List<Lead> listLead = new List<Lead>();
        listLead.add(searchLead);
        Test.startTest();
            service.leadRoundRobin(listLead);
        Test.stopTest();
    }

    @IsTest
    static void testSetPhonePrefix() {      
        Lead searchLead = [SELECT Phone FROM Lead WHERE FirstName = 'LeadService' LIMIT 1]; 
        Test.startTest();
            service.setPhonePrefix(searchLead);
        Test.stopTest();
        System.assertEquals('+34654789011', searchLead.Phone);
    }
}