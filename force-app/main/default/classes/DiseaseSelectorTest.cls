@isTest
public class DiseaseSelectorTest {
 
    @isTest
    static void testGetAllDiseaseByParam() {
        
        Disease__c disease = new Disease__c(
            Name = 'COVID-19',
            Synonims__c = 'Coronavirus',
            Speciality__c = 'Infecciosas'
        );

        insert disease;

        //Configuracion necesaria para testear query SOSL 
        Id [] fixedSearchResults= new Id[1];
        fixedSearchResults[0] = disease.Id;
        Test.setFixedSearchResults(fixedSearchResults);

        Test.startTest();
        DiseaseSelector diseaseSelector = new DiseaseSelector();
        String searchWords = 'Coronavirus';
        List<List<SObject>> results = diseaseSelector.getAllDiseaseByParam(searchWords);
        Test.stopTest();
        
        System.assertNotEquals(null, results, 'Los resultados no deberían ser nulos.');
        System.assert(results.size() > 0, 'Debería devolver al menos un registro.');
        System.debug(results);
        
    }
    @isTest
    private static void testGetDiseaseById(){
        Map<Id, Disease__c> diseaseMap = new Map<Id, Disease__c>([Select Id, Name from Disease__c]);
        Set<Id> diseaseIds = new Set<Id>(diseaseMap.keySet());
            
        Test.startTest();
        List<Disease__c> results = new DiseaseSelector().getDiseaseById (diseaseIds);
        Test.stopTest();

        System.assertEquals(diseaseIds.size(), results.size(), 'Size of the elements should be the same');
    }

    @isTest
    private static void testSelectBySpeciality() {
        List<Disease__c> domainList = [SELECT Id, Name,Speciality__c FROM Disease__c WITH USER_MODE LIMIT 2];

        Set<String> specialities = new Set<String>();

        for(Disease__c domain : domainList){
            specialities.add(domain.Speciality__c);
        }

        Test.startTest();
            List<Disease__c> result = new DiseaseSelector().selectBySpeciality(specialities);
        Test.stopTest();

        System.assertEquals(domainList.size(), result.size(), 'Size of both lists should be the same'); 
    }
}