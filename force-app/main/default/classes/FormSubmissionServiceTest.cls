@isTest
private class FormSubmissionServiceTest {

    @testSetup
    static void setup() { 
         FormSubmission__c form = new FormSubmission__c(
            CurrentStep__c = 1,
            Name = 'Test Form'
        );
        insert form;

        Valoracion__c val = new Valoracion__c(
            Name = 'Test Form',
            Stage__c = 'Sin Iniciar'
        );
        insert val;
    }

    @isTest
    static void testUpdateFormSubmission() {
        FormSubmission__c form = [SELECT Id FROM FormSubmission__c WHERE Name = 'Test Form' LIMIT 1];
        FormSubmissionService.FormSubmissionServiceImpl service = new FormSubmissionService.FormSubmissionServiceImpl();

        Test.startTest();
            service.updateFormSubmission(form);
        Test.stopTest();
    }   

    @isTest
    static void testCreateFormSubmission() {
        FormSubmissionService.FormSubmissionServiceImpl service = new FormSubmissionService.FormSubmissionServiceImpl();
         FormSubmission__c form = new FormSubmission__c(
            CurrentStep__c = 1,
            Name = 'Test Calculadora',
            Source__c = 'Calculadora'
        );

        Test.startTest();
            Map<String, Object> result = service.createFormSubmission(form);
        Test.stopTest();

        System.assertEquals(true, result.containsKey('success'), 'Create debe contener clave "success".');
    }
}