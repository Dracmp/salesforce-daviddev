@isTest
public class Handler_LeadTest {
    @testSetup
    static void setup() {
        // Create sample leads for testing
        List<Lead> leads = new List<Lead>();
        for (Integer i = 0; i < 5; i++) {
            leads.add(new Lead(FirstName = 'Test', LastName = 'Lead' + i, Company = 'Test Company'));
        }
        insert leads;
    }
    
    @isTest
    static void testOnBeforeInsert() {
        List<Lead> newLeads = new List<Lead>();
        for (Integer i = 0; i < 2; i++) {
            newLeads.add(new Lead(FirstName = 'Before', LastName = 'Insert' + i, Company = 'Test Before Insert Company'));
        }
        Test.startTest();
        insert newLeads;
        Test.stopTest();
        System.assertEquals(2, [SELECT COUNT() FROM Lead WHERE FirstName = 'Before']);
    }

    @isTest
    static void testOnBeforeUpdate() {
        List<Lead> leadsToUpdate = [SELECT Id, LastName FROM Lead LIMIT 2];
        for (Lead lead : leadsToUpdate) {
            lead.LastName = 'Updated';
        }
        Test.startTest();
        update leadsToUpdate;
        Test.stopTest();
        System.assertEquals(2, [SELECT COUNT() FROM Lead WHERE LastName = 'Updated']);
    }

    @isTest
    static void testOnBeforeDelete() {
        List<Lead> leadsToDelete = [SELECT Id FROM Lead LIMIT 2];
        Test.startTest();
        delete leadsToDelete;
        Test.stopTest();
        System.assertEquals(3, [SELECT COUNT() FROM Lead]);
    }

    @isTest
    static void testOnAfterInsert() {
        List<Lead> newLeads = new List<Lead>();
        for (Integer i = 0; i < 2; i++) {
            newLeads.add(new Lead(FirstName = 'After', LastName = 'Insert' + i, Company = 'Test After Insert Company'));
        }
        Test.startTest();
        insert newLeads;
        Test.stopTest();
        System.assertEquals(2, [SELECT COUNT() FROM Lead WHERE FirstName = 'After']);
    }

    @isTest
    static void testOnAfterUpdate() {
        List<Lead> leadsToUpdate = [SELECT Id, LastName FROM Lead LIMIT 2];
        for (Lead lead : leadsToUpdate) {
            lead.LastName = 'AfterUpdated';
        }
        Test.startTest();
        update leadsToUpdate;
        Test.stopTest();
        System.assertEquals(2, [SELECT COUNT() FROM Lead WHERE LastName = 'AfterUpdated']);
    }

    @isTest
    static void testOnAfterDelete() {
        List<Lead> leadsToDelete = [SELECT Id FROM Lead LIMIT 2];
        Test.startTest();
        delete leadsToDelete;
        Test.stopTest();
        System.assertEquals(3, [SELECT COUNT() FROM Lead]);
    }

    @isTest
    static void testOnAfterUndelete() {
        List<Lead> leadsToDelete = [SELECT Id FROM Lead LIMIT 2];
        delete leadsToDelete;
        Test.startTest();
        undelete leadsToDelete;
        Test.stopTest();
        System.assertEquals(5, [SELECT COUNT() FROM Lead]);
    }
}