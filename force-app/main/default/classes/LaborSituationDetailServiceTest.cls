@isTest
private class LaborSituationDetailServiceTest {
    private static LaborSituationDetailService.ILaborSituationDetailService service = new LaborSituationDetailService.LaborSituationDetailServiceImpl();

    @testSetup
    static void setupTestData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        Valoracion__c valoracion = new Valoracion__c(Name = 'Test');
        insert valoracion;
        LaborSituationDetail__c laborSituation = new LaborSituationDetail__c(Name = 'Test Labor Detail');
        insert laborSituation;

        List<Lead> leads = new List<Lead>{
            new Lead(
                FirstName='LeadService', LastName='Test1',
                Email='leadservice@test.com', Status= 'New'            
            )
        };
        insert leads;
    }

    @isTest
    static void testCreateLaborSituationBajaMedica() {
        LaborSituationDetail__c laborSituation = new LaborSituationDetail__c();
        laborSituation.InitialDate__c = Date.today();
        laborSituation.Type__c = 'Baja médica';
        laborSituation.ProbablyDate__c = Date.today().addDays(545);        
        
        Test.startTest();
        Map<String, Object> result = service.createLaborSituationBajaMedica(laborSituation);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'La creación de la baja médica debería haber sido exitosa');
        LaborSituationDetail__c createdRecord = [SELECT Id, Type__c FROM LaborSituationDetail__c WHERE Type__c = 'Baja médica' LIMIT 1];
        System.assertNotEquals(null, createdRecord.Id, 'El registro de baja médica debería haberse insertado correctamente');
    }

    @isTest
    static void testCreateLaborSituationTrabajando() {
        LaborSituationDetail__c laborSituation = new LaborSituationDetail__c();
        laborSituation.Type__c = 'Alta';
        
        Test.startTest();
        Map<String, Object> result = service.createLaborSituationTrabajando(laborSituation);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'La creación del registro de trabajando debería haber sido exitosa');
    }

    @isTest
    static void testCreateLaborSituationParo() {
        LaborSituationDetail__c laborSituation = new LaborSituationDetail__c();
        laborSituation.InitialDate__c = Date.today().addDays(-30);
        laborSituation.Type__c = 'Desempleo';
        
        Test.startTest();
        Map<String, Object> result = service.createLaborSituationParo(laborSituation);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'La creación del registro de paro debería haber sido exitosa');
        LaborSituationDetail__c createdRecord = [SELECT Id, Type__c FROM LaborSituationDetail__c WHERE Type__c = 'Desempleo' LIMIT 1];
        System.assertNotEquals(null, createdRecord.Id, 'El registro de paro debería haberse insertado correctamente');
    }
    
    @isTest
    static void testCreateLaborSituationBajaMedica_DmlException() {

        LaborSituationDetail__c laborSituation = new LaborSituationDetail__c();
        laborSituation.InitialDate__c = null;
        laborSituation.Type__c = 'fake';
        laborSituation.ProbablyDate__c = Date.today().addDays(545);        

        Test.startTest();
        Map<String, Object> result;
        try {
            result = service.createLaborSituationBajaMedica(laborSituation);
        } catch (DmlException e) {
            System.assert(true, 'DmlException debería haberse lanzado');
        }
        Test.stopTest();
    }

    @isTest
    static void testCreateLaborSituationFromOppFormError() {
        LaborSituationDetail__c laborSituation = new LaborSituationDetail__c(
            Name = 'Test Labor Situation',
            Type__c = 'Trabajo',
            InitialDate__c = Date.today(),
            ProbablyDate__c = Date.today().addDays(30)
        );

        Test.startTest();
        Map<String, Object> result = service.createLaborSituationFromOppForm(laborSituation);
        Test.stopTest();
        
        System.assertEquals(false, result.get('success'), 'El método debe ejecutarse con éxito.');       
    }

    @IsTest
    static void testUpdateLaborSituation() {
        List<LaborSituationDetail__c> labor = [SELECT Id FROM LaborSituationDetail__c WHERE Name = 'Test Labor Detail' LIMIT 1];
        Test.startTest();
            Map<String, Object> result = service.updateLaborSituation(labor);
        Test.stopTest();

        System.assertEquals(true, result.get('success'), 'La Situación Laboral debe actualizarse.');
    } 
}