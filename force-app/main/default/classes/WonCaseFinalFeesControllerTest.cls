@isTest
private class WonCaseFinalFeesControllerTest {

    @isTest
    static void getServiceByOpportunity_returnsNullWhenIdIsNull() {
        Test.startTest();
        Services__c result = WonCaseFinalFeesController.getServiceByOpportunity(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Expected null when no opportunity id is provided');
    }

    @isTest
    static void getServiceByOpportunity_returnsServiceForOpportunity() {
        Account account = new Account(Name = 'Cuenta Test');
        insert account;

        Opportunity opportunity = new Opportunity(
            Name = 'Oportunidad Test',
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            AccountId = account.Id
        );
        insert opportunity;

        Services__c service = new Services__c(
            Name = 'Servicio Test',
            Oportunidad__c = opportunity.Id,
            PricingModel__c = 'Porcentaje a Resultado',
            SuccessPercentage__c = 0.15,
            Payments__c = 2,
            ScheduledDate__c = Date.today(),
            PaymentMethod__c = '01',
            Iban__c = 'ES7921000418450200051332',
            Account__c = account.Id
        );
        insert service;

        Test.startTest();
        Services__c result = WonCaseFinalFeesController.getServiceByOpportunity(opportunity.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Expected a service to be returned');
        System.assertEquals(service.Id, result.Id, 'Should retrieve the service related to the opportunity');
        System.assertEquals(service.PricingModel__c, result.PricingModel__c, 'Pricing model should match the stored value');
        System.assertEquals(service.SuccessPercentage__c, result.SuccessPercentage__c, 'Success percentage should match the stored value');
    }

    @isTest
    static void getServiceByOpportunity_returnsNullWhenNoServiceExists() {
        Account account = new Account(Name = 'Cuenta Test 2');
        insert account;

        Opportunity opportunity = new Opportunity(
            Name = 'Oportunidad Sin Servicio',
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            AccountId = account.Id
        );
        insert opportunity;

        Test.startTest();
        Services__c result = WonCaseFinalFeesController.getServiceByOpportunity(opportunity.Id);
        Test.stopTest();

        System.assertEquals(null, result, 'Expected null when the opportunity has no related services');
    }

    @isTest
    static void savePayments_createsPayments() {
        Account account = new Account(Name = 'Cuenta Save');
        insert account;

        WonCaseFinalFeesController.PaymentDTO dto = new WonCaseFinalFeesController.PaymentDTO();
        dto.accountId = account.Id;
        dto.amount = 150.50;
        dto.paymentMethod = '01';
        dto.status = '';
        dto.extras = new Map<String, Object>{
            'Lawyer__c' => UserInfo.getUserId()
        };

        Test.startTest();
        Map<String, Object> response = WonCaseFinalFeesController.savePaymentsDtos(
            new List<WonCaseFinalFeesController.PaymentDTO>{ dto }
        );
        Test.stopTest();

        System.assertEquals(true, response.get('success'), 'Expected savePayments to succeed');

        List<Id> paymentIds = (List<Id>) response.get('paymentIds');
        System.assertEquals(1, paymentIds.size(), 'Expected one created payment id');

        Payment__c stored = [
            SELECT Account__c, PaymentAmount__c, PaymentDate__c, Status__c, PaymentMethod__c, Lawyer__c
            FROM Payment__c
            WHERE Id = :paymentIds[0]
        ];

        System.assertEquals(account.Id, stored.Account__c, 'Account should match the input data');
        System.assertEquals(150.50, stored.PaymentAmount__c, 'Amount should be preserved');
        System.assertEquals(Date.today(), stored.PaymentDate__c, 'Payment date defaults to today when not provided');
        System.assertEquals('01', stored.Status__c, 'Status defaults to pending when blank');
        System.assertEquals(UserInfo.getUserId(), stored.Lawyer__c, 'Lawyer should be stored');
    }

    @isTest
    static void savePayments_acceptsEmptyList() {
        Test.startTest();
        Map<String, Object> response = WonCaseFinalFeesController.savePaymentsDtos(
            new List<WonCaseFinalFeesController.PaymentDTO>()
        );
        Test.stopTest();

        System.assertEquals(false, response.get('success'), 'Expected failure when list is empty');
        System.assertEquals(true, response.containsKey('error'), 'Expected error message when list is empty');
    }

    @isTest
    static void savePayments_requiresAccount() {
        WonCaseFinalFeesController.PaymentDTO dto = new WonCaseFinalFeesController.PaymentDTO();
        dto.amount = 85.00;
        dto.paymentMethod = '01';

        Test.startTest();
        try {
            WonCaseFinalFeesController.savePaymentsDtos(
                new List<WonCaseFinalFeesController.PaymentDTO>{ dto }
            );
            System.assert(false, 'Expected savePayments to throw when the account is missing');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('accountId req.'), 'Expected validation message for missing account');
        }
        Test.stopTest();
    }
}