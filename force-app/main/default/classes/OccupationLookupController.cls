public with sharing class OccupationLookupController {
    @AuraEnabled(cacheable=true)
    public static List<Ocupaciones__c> searchOccupations(String searchTerm) {
        List<Ocupaciones__c> results = [
            SELECT Id, Name, CNO__c 
            FROM Ocupaciones__c 
            WHERE Name LIKE :('%' + searchTerm + '%') 
            ORDER BY Name ASC 
            LIMIT 5000
        ];
        return results;
    }
}