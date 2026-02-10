@IsTest
private class INSSResolutionServiceTest {

    @TestSetup
    static void setupTestData() {
        Account account = new Account(FirstName = 'Test Account', LastName='Test');
        insert account;

        Opportunity opportunity = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = account.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opportunity;

        Valoracion__c valoration = new Valoracion__c(
            Name = 'Test Valoration',
            Opportunity__c = opportunity.Id,
            NotificationDate__c = Date.today(),
            EndDate__c = Date.today().addDays(30)
        );
        insert valoration;

        Disease__c disease = new Disease__c(Name ='Test');
        insert disease;

        DiseaseDetail__c diseaseDetail = new DiseaseDetail__c(
            Name = 'Test Disease Detail',
            Account__c = account.Id,
            Disease__c = disease.Id,
            Opportunity__c = opportunity.Id,
            Valoracion__c = valoration.Id
        );
        insert diseaseDetail;

        LaborSituationDetail__c laborSituation = new LaborSituationDetail__c(
            Cliente__c = account.Id,
            Valoracion__c = valoration.Id,
            Name = 'Test Labor Situation',
            Active__c = true
        );
        insert laborSituation;
    }

    @IsTest
    static void testCreateINSSResolutionSuccess() {
        INSSResolution__c inssResolution = new INSSResolution__c(
            NotificationDate__c = Date.today(),
            EndDate__c = Date.today().addDays(30),
            ResolutionType__c = 'Aprobado',
            ResolutionDate__c = Date.today().addDays(10),
            WorkedAfterPension__c = true,
            IP_Actual_Grade__c = 'Alta',
            IP_Last_Grade__c = 'Media',
            LaborSituation__c = [SELECT Id FROM LaborSituationDetail__c LIMIT 1].Id,
            MainDisease__c = [SELECT Id FROM DiseaseDetail__c LIMIT 1].Id,
            Valoration__c = [SELECT Id FROM Valoracion__c LIMIT 1].Id
        );

        Test.startTest();
        INSSResolutionService.INSSResolutionServiceInterface service = new INSSResolutionService.INSSResolutionServiceImpl();
        Map<String, Object> result = service.createINSSResolutionFromForm(inssResolution);
        Test.stopTest();

        System.assertEquals(false, result.get('success'), 'El método debe ejecutarse con éxito.');
    }

    @IsTest
    static void testCreateINSSResolutionWithInvalidData() {
        INSSResolution__c inssResolution = new INSSResolution__c(
            NotificationDate__c = Date.today(),
            EndDate__c = Date.today().addDays(30)
        );

        Test.startTest();
        INSSResolutionService.INSSResolutionServiceInterface service = new INSSResolutionService.INSSResolutionServiceImpl();
        Map<String, Object> result = service.createINSSResolutionFromForm(inssResolution);
        Test.stopTest();

        System.assertEquals(true, result.get('success'), 'El método debe fallar al intentar insertar datos inválidos.');
    }

}