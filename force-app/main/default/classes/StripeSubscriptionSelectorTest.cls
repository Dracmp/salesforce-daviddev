@IsTest
private class StripeSubscriptionSelectorTest {

    @TestSetup
    static void setup() {
        Account pa1 = new Account(
            FirstName    = 'Sub',
            LastName     = 'Owner1',
            RecordTypeId = Schema.SObjectType.Account
                               .getRecordTypeInfosByDeveloperName()
                               .get('PersonAccount')
                               .getRecordTypeId()
        );
        insert pa1;

        Account pa2 = new Account(
            FirstName    = 'Sub',
            LastName     = 'Owner2',
            RecordTypeId = pa1.RecordTypeId
        );
        insert pa2;

        insert new StripeSubscription__c(
            AccountId__c          = pa1.Id,
            StripeId__c           = 'sub_active_001',
            PlanName__c           = 'Plan A',
            Amount__c             = 999,
            NextRenewalDate__c    = Date.today().addDays(30),
            SubscriptionStatus__c = 'Activo'
        );

        insert new StripeSubscription__c(
            AccountId__c          = pa2.Id,
            StripeId__c           = 'sub_other_001',
            PlanName__c           = 'Plan B',
            Amount__c             = 500,
            NextRenewalDate__c    = Date.today().addDays(10),
            SubscriptionStatus__c = 'Cancelado Cliente'
        );
    }

    @IsTest
    static void test_selectActiveByAccountId_returns_only_one_active() {
        Id accId = [SELECT Id FROM Account WHERE LastName='Owner1' LIMIT 1].Id;
        StripeSubscriptionSelector sel = new StripeSubscriptionSelector();
        Test.startTest();
        List<StripeSubscription__c> res = sel.selectActiveByAccountId(new Set<Id>{ accId });
        Test.stopTest();
        System.assert(res.size() == 1 && res[0].AccountId__c == accId && res[0].StripeId__c == 'sub_active_001');
    }

    @IsTest
    static void test_selectByStripeId_returns_matching_records() {
        StripeSubscriptionSelector sel = new StripeSubscriptionSelector();
        Set<String> ids = new Set<String>{ 'sub_active_001', 'sub_other_001' };
        Test.startTest();
        List<StripeSubscription__c> res = sel.selectByStripeId(ids);
        Test.stopTest();
        Set<String> got = new Set<String>();
        for (StripeSubscription__c s : res) got.add(s.StripeId__c);
        System.assert(res.size() == 2 && got == ids);
    }
}