@isTest
private class ValSectionMedicalDataControllerTest {

    @testSetup
    static void setup() {
        // Create Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create Disease
        Disease__c testDisease = new Disease__c(Name = 'Artritis');
        insert testDisease;

        // Create Valoracion
        Valoracion__c testValoracion = new Valoracion__c(Name = 'Test Valoracion');
        insert testValoracion;

        // Create DiseaseDetail records linked to Account and Valoracion
        DiseaseDetail__c answered = new DiseaseDetail__c(
            Name = 'Answered Disease',
            Valoracion__c = testValoracion.Id,
            Disease__c = testDisease.Id,
            Account__c = testAccount.Id,
            QuestionsAnswered__c = true,
            DiagnosisDate__c = Date.newInstance(2023, 5, 1),
            Limitation__c = 'Mobility issues',
            Treatments__c = 'Physical therapy',
            Last_Visit__c = Date.today().addDays(-60),
            Next_Visit__c = Date.today().addDays(30)
        );

        DiseaseDetail__c unanswered = new DiseaseDetail__c(
            Name = 'Unanswered Disease',
            Valoracion__c = testValoracion.Id,
            Disease__c = testDisease.Id,
            Account__c = testAccount.Id,
            QuestionsAnswered__c = false
        );

        insert new List<DiseaseDetail__c>{answered, unanswered};
    }

    @isTest
    static void testGetDiseasesForContext() {
        Valoracion__c testValoracion = [SELECT Id FROM Valoracion__c LIMIT 1];

        // This triggers both the fallback path and the production logic
        List<DiseaseDetail__c> result = ValSectionMedicalDataController.getDiseasesForContext(testValoracion.Id);

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(2, result.size(), 'Should return 2 DiseaseDetail__c records');

        Boolean hasAnswered = false;
        Boolean hasUnanswered = false;

        for (DiseaseDetail__c d : result) {
            if (d.QuestionsAnswered__c) hasAnswered = true;
            else hasUnanswered = true;
        }

        System.assert(hasAnswered, 'Should include answered record');
        System.assert(hasUnanswered, 'Should include unanswered record');
    }

        @isTest
    private static void testHasPendingDiseaseQuestions_True() {
        Account testAcc = new Account(LastName = 'Test', FirstName = 'User');
        insert testAcc;

        Disease__c disease = [SELECT Id FROM Disease__c LIMIT 1];

        DiseaseDetail__c detail = new DiseaseDetail__c(
            Account__c = testAcc.Id,
            Disease__c = disease.Id,
            QuestionsAnswered__c = false
        );
        insert detail;

        Test.startTest();
        Boolean result = ValSectionMedicalDataController.hasPendingDiseaseQuestions(testAcc.Id);
        Test.stopTest();

        System.assertEquals(true, result, 'Should return true if any disease questions are not answered');
    }
    @isTest
    private static void testHasPendingDiseaseQuestions_False() {
        Account testAcc = new Account(LastName = 'Test2', FirstName = 'User');
        insert testAcc;

        Disease__c disease = [SELECT Id FROM Disease__c LIMIT 1];

        DiseaseDetail__c detail = new DiseaseDetail__c(
            Account__c = testAcc.Id,
            Disease__c = disease.Id,
            QuestionsAnswered__c = true
        );
        insert detail;

        Test.startTest();
        Boolean result = ValSectionMedicalDataController.hasPendingDiseaseQuestions(testAcc.Id);
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false if all disease questions are answered');
    }

}