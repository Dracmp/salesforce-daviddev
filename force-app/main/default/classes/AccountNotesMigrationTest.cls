@isTest
private class AccountNotesMigrationTest {
    @testSetup
    static void setup() {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ Counter_del2__c.SObjectType, Account.SObjectType }
        );

        Counter_del2__c c = new Counter_del2__c(
            JUB__c = 1,
            SS__c = 1,
            LA__c = 1,
            CI__c = 1,
            CO__c = 1,
            CP__c = 1,
            RO__c = 1
        );

        Account a = new Account(
            FirstName = 'Peter',
            LastName = 'Parker',
            PersonBirthdate = System.today().addYears(-33),
            PersonEmail = 'test@class.com',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                .get('PersonAccount')
                .getRecordTypeId(),
            Notas__pc = 'test'
        );

        uow.registerNew(c);
        uow.registerNew(a);
        uow.commitWork();
    }

    @isTest
    static void batchExecutionTest() {
        Test.startTest();
        Database.executeBatch(new AccountNotesMigration(), 1);
        Test.stopTest();
        List<Account> accounts = new List<Account>([SELECT Id, Notas__pc FROM Account]);
        List<ContentDocumentLink> links = new List<ContentDocumentLink>(
            [SELECT Id FROM ContentDocumentLink WHERE LinkedEntityId = :accounts[0].Id]
        );
        Assert.areEqual(null, accounts[0].Notas__pc);
        Assert.areEqual(1, links.size());
    }
}