@isTest
public class ZapierApiServiceTest {

    @testSetup
    static void setupTestData() {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType> {
                Counter_del2__c.SObjectType,
                Account.SObjectType,
                Product2.SObjectType,
                PricebookEntry.SObjectType,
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
            RecordTypeId    = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId(),
            StripeId__pc    = 'cus_MCxrSrjF5tFXn7'
        );

        Product2 product = new Product2(
            Name = 'PRE plus mensual'
        );

        PricebookEntry pbe = new PricebookEntry(
            IsActive = true,
            UnitPrice = 178.41,
            Pricebook2Id = Test.getStandardPricebookId(),
            StripePriceId__c = 'price_1LGVr7KMVTFwDTx7vP4pvnyr'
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
            ),
            new Payment__c(
                Status__c           = '04',
                ScheduledDate__c    = System.today().addDays(-5),
                PaymentMethod__c    = '01'
            )
        };

        uow.registerNew(c);
        uow.registerNew(a);
        uow.registerNew(product);
        uow.registerNew(pbe, PricebookEntry.Product2Id, product);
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
    static void testSuccessfulPayment() {
        List<Opportunity> opportunities = new List<Opportunity>([SELECT Id FROM Opportunity]);

        ZapierApiService.StripeEvent event = new ZapierApiService.StripeEvent();

        event.type = 'invoice.paid';
        event.customer = 'cus_MCxrSrjF5tFXn7';
        event.subscription = 'SubscriptionId';
        event.price_id = 'price_1LGVr7KMVTFwDTx7vP4pvnyr';
        event.charge = 'ch_3OixDiKMVTFwDTx70j0k4NFH';
        event.amount_total = 17841;
        event.opportunity_id = opportunities[0].Id;

        ZapierApiService.doPost(event);

        //event.type = 'charge.refunded';
        event.charge = 'ch_3OixDiKMVTFwDTx70j0k4NFJ';

        ZapierApiService.doPost(event);
    }

    @isTest
    static void testRefundedPayment() {
        List<Opportunity> opportunities = new List<Opportunity>([SELECT Id FROM Opportunity]);

        ZapierApiService.StripeEvent event = new ZapierApiService.StripeEvent();

        event.type = 'invoice.paid';
        event.customer = 'cus_MCxrSrjF5tFXn7';
        event.subscription = 'SubscriptionId';
        event.price_id = 'price_1LGVr7KMVTFwDTx7vP4pvnyr';
        event.charge = 'ch_3OixDiKMVTFwDTx70j0k4NFH';
        event.amount_total = 17841;
        event.opportunity_id = opportunities[0].Id;

        ZapierApiService.doPost(event);

        event.type = 'charge.refunded';

        ZapierApiService.doPost(event);
    }

    @isTest
    static void testCancelledSubscription() {
        List<Opportunity> opportunities = new List<Opportunity>([SELECT Id FROM Opportunity]);

        ZapierApiService.StripeEvent event = new ZapierApiService.StripeEvent();

        event.type = 'invoice.paid';
        event.customer = 'cus_MCxrSrjF5tFXn7';
        event.subscription = 'sub_1NaZqMKMVTFwDTx7Ucx63M99';
        event.price_id = 'price_1LGVr7KMVTFwDTx7vP4pvnyr';
        event.charge = 'ch_3OixDiKMVTFwDTx70j0k4NFH';
        event.amount_total = 17841;
        event.opportunity_id = opportunities[0].Id;

        ZapierApiService.doPost(event);

        ZapierApiService.Subscription sub = new ZapierApiService.Subscription();

        sub.customer = 'cus_MCxrSrjF5tFXn7';
        sub.subscription = 'sub_1NaZqMKMVTFwDTx7Ucx63M99';

        ZapierApiService.doPatch(sub);
    }
}