@isTest
private class OpportunityWizardServiceTest {
    @testSetup
    static void setup() {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType> {
                Counter_del2__c.SObjectType,
                Account.SObjectType,
                Product2.SObjectType,
                PricebookEntry.SObjectType,
                Opportunity.SObjectType,
                OpportunityLineItem.SObjectType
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

        Product2 p = new Product2(
            Name = 'Revisión de oficio'
        );

        PricebookEntry e = new PricebookEntry(
            Pricebook2Id = Test.getStandardPricebookId(),
            IsActive = true,
            UnitPrice = 100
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

        OpportunityLineItem i = new OpportunityLineItem(
            Quantity = 1,
            UnitPrice = 100
        );

        uow.registerNew(c);
        uow.registerNew(a);
        uow.registerNew(p);
        uow.registerNew(e, PricebookEntry.Product2Id, p);
        uow.registerNew(o, Opportunity.AccountId, a);
        uow.registerNew(i, OpportunityLineItem.PriceBookEntryId, e);
        uow.registerRelationship(i, OpportunityLineItem.OpportunityId, o);
        uow.commitWork();
    }

    @isTest
    static void sendEmailTest() {
        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT Id
            FROM Opportunity
        ]);

        Test.startTest();
        OpportunityWizardService.sendPaymentMail(opportunities[0].Id);
        OpportunityWizardService.sendBookingMail(opportunities[0].Id);
        Test.stopTest();
    }

    @isTest
    static void utilitiesTest() {
        Test.startTest();
        OpportunityWizardService.monthsUntilToday(System.today().addMonths(-3));
        OpportunityWizardService.base64EncodeString('Hello world!');
        Test.stopTest();
    }

    @isTest
    static void generateCalendlyUrlTest() {
        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT Id
            FROM Opportunity
        ]);

        Test.startTest();
        OpportunityWizardService.getCalendlyUrl(opportunities[0].Id);
        Test.stopTest();
    }
}