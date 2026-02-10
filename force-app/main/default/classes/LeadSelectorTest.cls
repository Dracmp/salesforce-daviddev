@isTest
private class LeadSelectorTest {

    @testSetup
    static void setup() {   
        List<Lead> leads = new List<Lead>{
            new Lead(
                FirstName='LeadService', LastName='Test1',
                Email='leadservice@test.com', Status= 'New'            
            )
        };
        insert leads;
    }

    @IsTest
    static void testSelectById() {
        LeadSelector selector = new LeadSelector();

        String searchLead = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 
        Test.startTest();
            Lead lead = selector.selectById(new Set<Id>{searchLead})[0];
        Test.stopTest();
        System.assert(lead != null, 'Debe devolver un lead.');
    }

}