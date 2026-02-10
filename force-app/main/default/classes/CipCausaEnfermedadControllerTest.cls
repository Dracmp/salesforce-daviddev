@IsTest
public class CipCausaEnfermedadControllerTest {

    static Id interviewId;
    static Id mainDiseaseId;
    static List<Disease__c> diseases;
    
    @TestSetup
    static void setupTestData() {
        diseases = new List<Disease__c>();

        for (Integer i = 0; i < 2; i++) {
            Disease__c disease = new Disease__c(Name = 'Disease ' + i);
            diseases.add(disease);
        }
        insert diseases;

        mainDiseaseId = diseases[0].Id;
        
        Disease__c diseaseNotFound = new Disease__c(Name = 'Infecciosas');
        insert diseaseNotFound;
        
        CalculatorInterview__c cI = new CalculatorInterview__c();
		insert cI;
        
        interviewId = [SELECT Id FROM CalculatorInterview__c LIMIT 1].Id;
    }

    @IsTest
    static void testGetDiseases() {
        setupTestData();
        
        Test.startTest();
        Map<String, Object> result = CipCausaEnfermedadController.getDiseases('testParam');
        Test.stopTest();

        System.assert(result != null, 'El resultado no debe ser nulo.');
        System.assert(result.containsKey('diseases'), 'Debe contener la clave diseases.');
        System.assert(result.containsKey('found'), 'Debe contener la clave found.');
    }
    
    @IsTest
    static void testGetPicklistSpecialityValues() {
        setupTestData();

        Test.startTest();
        List<String> picklistValues = CipCausaEnfermedadController.getPicklistSpecialityValues();
        Test.stopTest();

        System.assert(picklistValues != null && !picklistValues.isEmpty(), 'La lista de selección no debe ser nula ni vacía.');
    }
    
    @IsTest
    static void testCreateDiseasePrimaryNotFound() {
        setupTestData();
        List<Map<Object, Object>> secondaryDiseasesMap = new List<Map<Object, Object>>();
        List<Map<String, Object>> inputDiseaseNotFoundMap = new List<Map<String, Object>>();
        
        Map<String, Object> primaryDiseaseNotFound = new Map<String, Object>{
            'speciality' => 'Infecciosas',
            'input' => 'Síntoma extraño',
            'type' => 'primary'
        };
        inputDiseaseNotFoundMap.add(primaryDiseaseNotFound);

        Test.startTest();
        Map<String, Object> result = CipCausaEnfermedadController.createDisease(null, interviewId, secondaryDiseasesMap, inputDiseaseNotFoundMap, 'Accidente de Trabajo');
        Test.stopTest();

        System.assert(result != null && (Boolean)result.get('success'), 'Debe ser exitoso al crear la enfermedad principal no encontrada.');
    }
    
     @IsTest
    static void testCreateDiseaseErrorHandling() {
        Test.startTest();
        try {
            CipCausaEnfermedadController.createDisease(null, null, null, null, 'Accidente de Trabajo');
            System.assert(false, 'Debe lanzar una excepción cuando falten parámetros.');
        } catch (AuraHandledException e) {
            System.assertEquals('Script-thrown exception', e.getMessage(), 'Debe capturar la excepción correctamente.');
        }
        Test.stopTest();
    }
}