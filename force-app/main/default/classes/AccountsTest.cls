@isTest
private class AccountsTest {
    @testSetup
    static void setup() {
        Account a = new Account(
            FirstName = 'test',
            LastName = 'test',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('PersonAccount')
            .getRecordTypeId()
        );
        insert a;
    }

    @isTest
    static void assignToCadenceTest() {
        List<Account> accounts = new List<Account>([
            SELECT Id FROM Account
        ]);
        accounts[0].LifecycleStageHubspot__pc = 'marketingqualifiedlead';
        update accounts;
    }
}