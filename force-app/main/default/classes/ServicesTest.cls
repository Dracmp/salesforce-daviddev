@isTest
private class ServicesTest {
    @testSetup
    static void setup() {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType> {
                Counter_del2__c.SObjectType,
                Account.SObjectType,
                Opportunity.SObjectType,
                Services__c.SObjectType
            }
        );

        Counter_del2__c c = new Counter_del2__c(
            JUB__c  = 1,
            SS__c   = 1,
            LA__c   = 1,
            CI__c   = 1,
            CO__c   = 1,
            CP__c   = 1,
            RO__c   = 1
        );

        Account a = new Account(
            FirstName       = 'Peter',
            LastName        = 'Parker',
            PersonBirthdate = System.today().addYears(-33),
            RecordTypeId    = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
        );

        Opportunity o = new Opportunity(
            Name                            = 'Test',
            Responsible__c                  = UserInfo.getUserId(),
            RecordTypeId                    = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Valoracion').getRecordTypeId(),
            StageName                       = 'Analysing',
            CloseDate                       = System.today(),
            BuyerPersona__c                 = '01'
        );

        Services__c s = new Services__c(
            Name        = 'Test',
            Precio__c   = 2000,
            Payments__c = 3
        );

        uow.registerNew(c);
        uow.registerNew(a);
        uow.registerNew(o, Opportunity.AccountId, a);
        uow.registerNew(s, Services__c.Account__c, a);
        uow.registerRelationship(s, Services__c.Oportunidad__c, o);

        uow.commitWork();
    }

    @isTest
    static void contractSignatureTest() {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType> {
                Services__c.SObjectType
            }
        );

        List<Services__c> services = new List<Services__c>([
            SELECT Id FROM Services__c
        ]);

        services[0].ValidatedIdStage__c = 'Retrieved';
        services[0].ScheduledDate__c = System.today().addMonths(1);

        uow.registerDirty(services[0]);
        uow.commitWork();

        List<Payment__c> payments = new List<Payment__c>([
            SELECT Id FROM Payment__c
        ]);

        Assert.areEqual(3, payments.size());

        update payments;
    }
}