@isTest
private class UtilsDiseaseDetailControllerTest {

    @testSetup
    static void setup() {  
        List<Disease__c> diseases = new List<Disease__c>();
        for (Integer i = 0; i < 2; i++) {
            Disease__c disease = new Disease__c(Name = 'Disease ' + i, Speciality__c = 'Traumatología');
            diseases.add(disease);
        }
        insert diseases;

        Disease__c disease = new Disease__c
            (Name = 'Traumatología', Speciality__c = 'Traumatología')
        ;
        insert disease;
    }

    @isTest
    static void testGetDiseases() {
        Test.startTest();
        Map<String, Object> result = UtilsDiseaseDetailController.getDiseases('Disease');
        Test.stopTest();

        System.assert(result != null, 'El resultado no debe ser nulo.');
        System.assert(result.containsKey('diseases'), 'Debe contener la clave diseases.');
        System.assert(result.containsKey('found'), 'Debe contener la clave found.'); 
    }

    @isTest
    static void testGetPicklistSpecialityValues() {        
        Test.startTest();
        List<Disease__c> picklistValues = UtilsDiseaseDetailController.getPicklistSpecialityValues();
        Test.stopTest();

        System.assert(picklistValues != null && !picklistValues.isEmpty(), 'La lista de selección no debe ser nula ni vacía.');
    }
}