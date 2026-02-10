@isTest
public class CipSituacionActualControllerTest {

    @testSetup
    static void setupTestData() {
        
        CalculatorInterview__c interview = new CalculatorInterview__c();
        insert interview;
    }


    @isTest
    static void testCreateLaborSituationDetailBajaMedica() {
    
        CipSituacionActualController.LaborSituationDetailDTO dto = new CipSituacionActualController.LaborSituationDetailDTO();
        dto.contingencia = '01'; 
        dto.fechaBajaMedica = Date.today();
        dto.probablyDate = Date.today().addDays(545);
        dto.type = 'bajaMedica';
        dto.active = true;
        dto.interview = [SELECT Id FROM CalculatorInterview__c LIMIT 1].Id;

        Test.startTest();
        Map<String, Object> result = CipSituacionActualController.createLaborSituationDetail(dto);
        Test.stopTest();

        System.assertEquals(true, result.get('success'));
    }

    @isTest
    static void testCreateLaborSituationDetailTrabajando() {
    
        CipSituacionActualController.LaborSituationDetailDTO dto = new CipSituacionActualController.LaborSituationDetailDTO();
        dto.type = 'trabajando';
        dto.active = true;
        dto.interview = [SELECT Id FROM CalculatorInterview__c LIMIT 1].Id;

        Test.startTest();
        Map<String, Object> result = CipSituacionActualController.createLaborSituationDetail(dto);
        Test.stopTest();

         System.assertEquals(true, result.get('success'));
    }

    @isTest
    static void testCreateLaborSituationDetailParo() {

        CipSituacionActualController.LaborSituationDetailDTO dto = new CipSituacionActualController.LaborSituationDetailDTO();
        dto.fechaParo = Date.today().addDays(-30);
        dto.type = 'paro';
        dto.active = true;
        dto.interview = [SELECT Id FROM CalculatorInterview__c LIMIT 1].Id;

        Test.startTest();
        Map<String, Object> result = CipSituacionActualController.createLaborSituationDetail(dto);
        Test.stopTest();

 		System.assertEquals(true, result.get('success'));
    }
}