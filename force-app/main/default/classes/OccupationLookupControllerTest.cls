@isTest(SeeAllData=true) // Allow access to real org data
private class OccupationLookupControllerTest {

    @isTest
    static void testSearchOccupations_ValidSearch() {
        // Query an existing occupation in the org
        List<Ocupaciones__c> existingRecords = [SELECT Id, Name FROM Ocupaciones__c LIMIT 1];
        System.assert(existingRecords.size() > 0, 'No Ocupaciones__c records found in the org!');

        String searchName = existingRecords[0].Name;

        Test.startTest();
        List<Ocupaciones__c> results = OccupationLookupController.searchOccupations(searchName);
        Test.stopTest();

        System.assertNotEquals(0, results.size(), 'No occupations found for valid search');
        System.assertEquals(searchName, results[0].Name, 'Unexpected occupation returned');
    }

    @isTest
    static void testSearchOccupations_NoResults() {
        Test.startTest();
        List<Ocupaciones__c> results = OccupationLookupController.searchOccupations('NonexistentJob');
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Unexpected occupations found for invalid search');
    }

    @isTest
    static void testSearchOccupations_EmptySearch() {
        Test.startTest();
        List<Ocupaciones__c> results = OccupationLookupController.searchOccupations('');
        Test.stopTest();

        System.assert(results.size() > 0, 'Empty search should return all records');
    }

    @isTest
    static void testSearchOccupations_LimitEnforced() {
        Test.startTest();
        List<Ocupaciones__c> results = OccupationLookupController.searchOccupations('');
        Test.stopTest();

        System.assert(results.size() <= 5000, 'Returned more records than limit allows');
    }
}