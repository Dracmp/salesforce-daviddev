@isTest
public class PaymentEmailNotificationTest {

    @testSetup
    static void setupTestData() {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType> {
                Counter_del2__c.SObjectType,
                Account.SObjectType,
                Opportunity.SObjectType,
                Services__c.SObjectType,
                Payment__c.SObjectType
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
            PersonEmail     = 'test@class.com',
            RecordTypeId    = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
        );

        Opportunity o = new Opportunity(
            Name                            = 'Test',
            Responsible__c                  = UserInfo.getUserId(),
            RecordTypeId                    = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Valoracion').getRecordTypeId(),
            StageName                       = 'Analysing',
            CloseDate                       = System.today(),
            BuyerPersona__c                 = '01',
            Pricebook2Id                    = Test.getStandardPricebookId()
        );

        Services__c s = new Services__c(
            Name        = 'Test',
            Precio__c   = 2000,
            Payments__c = 3
        );

        List<Payment__c> payments = new List<Payment__c>{
            new Payment__c(
                Status__c           = '01',
                PaymentMethod__c    = '01',
                ScheduledDate__c    = System.today().addDays(3)
            ),
            new Payment__c(
                Status__c           = '02',
                ScheduledDate__c    = System.today().addDays(-3),
                PaymentMethod__c    = '01'
            ), new Payment__c(
                Status__c           = '02',
                ScheduledDate__c    = System.today().addDays(-3),
                PaymentMethod__c    = '01'
            ),
            new Payment__c(
                Status__c           = '04',
                ScheduledDate__c    = System.today().addDays(-5),
                PaymentMethod__c    = '01'
            ),
            new Payment__c(
                Status__c           = '04',
                ScheduledDate__c    = System.today(),
                PaymentMethod__c    = '02'
            )
        };

        uow.registerNew(c);
        uow.registerNew(a);
        uow.registerNew(o, Opportunity.AccountId, a);
        uow.registerNew(s, Services__c.Account__c, a);
        uow.registerRelationship(s, Services__c.Oportunidad__c, o);
        uow.registerNew(payments);

        for (Payment__c p : payments) {
            uow.registerRelationship(p, Payment__c.Service__c, s);
        }

        uow.commitWork();
    }

    @isTest
    static void testBatchExecution() {
        Test.startTest();
            String cron ='0 48 * * * ?'; 
            System.schedule('Test schedule', cron, new PaymentEmailNotification());
        Test.stopTest();
    }
}