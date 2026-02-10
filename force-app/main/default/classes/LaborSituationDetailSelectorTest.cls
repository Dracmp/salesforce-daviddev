@isTest
private class LaborSituationDetailSelectorTest {

    @testSetup
    static void setupTestData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;        
    }

    @IsTest
    static void testSelectByConvertedAccount() {
        LaborSituationDetailSelector selector = new LaborSituationDetailSelector();

        String accountId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;
        Test.startTest();
            List<LaborSituationDetail__c> labor = selector.selectByConvertedAccount(new Set<String>{ accountId });
        Test.stopTest();

        System.assert(labor.isEmpty(), 'Debo obtener los campos de una situación Laboral.');
    }  

}