@isTest
private class DiseaseDetailSelectorTest {

    @testSetup
    static void setupTestData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;       
    }

    @IsTest
    static void testSelectByConvertedAccount() {
        DiseaseDetailSelector selector = new DiseaseDetailSelector();

        String accountId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;
        Test.startTest();
            List<DiseaseDetail__c> disase = selector.selectByConvertedAccount(new Set<String>{ accountId });
        Test.stopTest();

        System.assert(disase.isEmpty(), 'Debo obtener los campos de una situación Laboral.');
    }  

}