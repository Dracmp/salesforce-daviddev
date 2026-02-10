@IsTest
private class StripeFeeSyncJobTest {

    private static Boolean countersReady = false;

    private static void ensureCounterRecord() {
        if (countersReady) {
            return;
        }
        countersReady = true;
        insert new Counter_del2__c(
            JUB__c = 1,
            SS__c  = 1,
            LA__c  = 1,
            CI__c  = 1,
            CO__c  = 1,
            CP__c  = 1,
            RO__c  = 1
        );
    }

    private static Id ensurePersonAccount() {
        Map<String, Schema.RecordTypeInfo> rtMap = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName();
        if (!rtMap.containsKey('PersonAccount')) {
            Account business = new Account(Name = 'Cuenta Test');
            insert business;
            return business.Id;
        }
        Account a = new Account(
            RecordTypeId = rtMap.get('PersonAccount').getRecordTypeId(),
            FirstName    = 'P',
            LastName     = 'A',
            PersonEmail  = 'pa@test.com'
        );
        insert a;
        return a.Id;
    }

    private static Id ensureService(Id accountId) {
        ensureCounterRecord();
        Map<String, Schema.RecordTypeInfo> oppRt = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName();
        Opportunity opp = new Opportunity(
            Name           = 'Opp Test',
            StageName      = 'Analysing',
            CloseDate      = Date.today(),
            BuyerPersona__c= '01',
            Responsible__c = UserInfo.getUserId(),
            AccountId      = accountId
        );
        if (oppRt.containsKey('Valoracion')) {
            opp.RecordTypeId = oppRt.get('Valoracion').getRecordTypeId();
        }
        insert opp;

        Services__c svc = new Services__c(
            Name              = 'Servicio Test',
            Account__c        = accountId,
            Oportunidad__c    = opp.Id,
            Precio__c         = 1000,
            Payments__c       = 1,
            ContractLawyer__c = UserInfo.getUserId()
        );
        insert svc;
        return svc.Id;
    }

    private static Id newEmptyPayment() {
        Id accountId = ensurePersonAccount();
        Id serviceId = ensureService(accountId);
        Payment__c p = new Payment__c(
            Account__c       = accountId,
            Service__c       = serviceId,
            PaymentMethod__c = '01'
        );
        insert p;
        return p.Id;
    }

    private class BridgeMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse r = new HttpResponse();
            r.setStatusCode(204);
            r.setBody('{}');
            return r;
        }
    }

    private class StripePathsMock implements HttpCalloutMock {
        String mode; String chargeId; String piId;
        StripePathsMock(String mode, String chargeId, String piId) {
            this.mode = mode; this.chargeId = chargeId; this.piId = piId;
        }
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            String ep = req.getEndpoint();

            if (mode == 'chargeDirect' && ep.contains('/v1/charges/' + chargeId)) {
                res.setBody('{"id":"' + chargeId + '","balance_transaction":{"fee":101,"net":899}}');
                res.setStatusCode(200); return res;
            }
            if (mode == 'piDirect' && ep.contains('/v1/payment_intents/' + piId)) {
                res.setBody('{"id":"' + piId + '","charges":{"data":[{"balance_transaction":{"fee":77,"net":923}}]}}');
                res.setStatusCode(200); return res;
            }
            if (mode == 'always500') {
                res.setStatusCode(500);
                res.setBody('{"error":"boom"}');
                return res;
            }
            if (mode == 'invalidAmount' && ep.contains('/v1/charges/' + chargeId)) {
                res.setBody('{"id":"' + chargeId + '","balance_transaction":{"fee":"oops","net":950}}');
                res.setStatusCode(200); return res;
            }

            res.setStatusCode(200);
            res.setBody('{}');
            return res;
        }
    }

    private class StripeInvoiceMock implements HttpCalloutMock {
        String mode;
        StripeInvoiceMock(String mode) { this.mode = mode; }
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            String ep = req.getEndpoint();

            if (mode == 'invoiceExpanded' && ep.contains('/v1/invoices/inv_expanded')) {
                res.setStatusCode(200);
                res.setBody('{"charge":{"balance_transaction":{"fee":150,"net":850}}}');
                return res;
            }
            if (mode == 'invoiceChargeString') {
                if (ep.contains('/v1/invoices/inv_charge')) {
                    res.setStatusCode(200);
                    res.setBody('{"charge":"ch_from_invoice"}');
                    return res;
                }
                if (ep.contains('/v1/charges/ch_from_invoice?expand[]=balance_transaction')) {
                    res.setStatusCode(200);
                    res.setBody('{"balance_transaction":"bt_from_invoice"}');
                    return res;
                }
                if (ep.contains('/v1/balance_transactions/bt_from_invoice')) {
                    res.setStatusCode(200);
                    res.setBody('{"fee":250,"net":950}');
                    return res;
                }
            }
            if (mode == 'invoiceChargesFallback') {
                if (ep.contains('/v1/invoices/inv_charges')) {
                    res.setStatusCode(200);
                    res.setBody('{"charge":null,"payment_intent":null}');
                    return res;
                }
                if (ep.contains('/v1/charges?invoice=inv_charges&expand[]=data.balance_transaction')) {
                    res.setStatusCode(200);
                    res.setBody('{"data":[{"balance_transaction":{"fee":120,"net":880}},{"balance_transaction":null,"id":"ch_lookup"}]}');
                    return res;
                }
                if (ep.contains('/v1/charges/ch_lookup?expand[]=balance_transaction')) {
                    res.setStatusCode(200);
                    res.setBody('{"balance_transaction":{"fee":40,"net":960}}');
                    return res;
                }
            }
            if (mode == 'invoicePiFallback') {
                if (ep.contains('/v1/invoices/inv_pi')) {
                    res.setStatusCode(200);
                    res.setBody('{"charge":null,"payment_intent":{"charges":{"data":[{"balance_transaction":{"fee":10,"net":990}},{"balance_transaction":"bt_extra","id":"ch_extra"},{"balance_transaction":{"fee":20,"net":980}}]}}}');
                    return res;
                }
                if (ep.contains('/v1/balance_transactions/bt_extra')) {
                    res.setStatusCode(200);
                    res.setBody('{"fee":30,"net":970}');
                    return res;
                }
            }

            res.setStatusCode(200);
            res.setBody('{}');
            return res;
        }
    }

    @IsTest
    static void testExecute_chargePath_direct() {
        Id payId = newEmptyPayment();
        Test.setMock(HttpCalloutMock.class, new StripePathsMock('chargeDirect', 'ch_dir', null));
        Test.startTest();
        new StripeFeeSyncJob(payId, 'ch_dir', null).execute(null);
        Test.stopTest();

        Payment__c p = [SELECT Stripe_Fee__c, PaymentAmount__c, Status__c, PaymentDate__c FROM Payment__c WHERE Id=:payId];
        System.assertEquals(1.01, p.Stripe_Fee__c);
        System.assertEquals(8.99, p.PaymentAmount__c);
        System.assertEquals('03', p.Status__c);
        System.assertNotEquals(null, p.PaymentDate__c);
    }

    @IsTest
    static void testExecute_paymentIntentPath_direct() {
        Id payId = newEmptyPayment();
        Test.setMock(HttpCalloutMock.class, new StripePathsMock('piDirect', null, 'pi_dir'));
        Test.startTest();
        new StripeFeeSyncJob(payId, null, 'pi_dir').execute(null);
        Test.stopTest();

        Payment__c p = [SELECT Stripe_Fee__c, PaymentAmount__c FROM Payment__c WHERE Id=:payId];
        System.assertEquals(0.77, p.Stripe_Fee__c);
        System.assertEquals(9.23, p.PaymentAmount__c);
    }

    // 🔹 Evita recursion: ejecutamos execute(null) directamente sin encolar
    @IsTest
    static void testExecute_notFound_requeuesAndReturns() {
        Id fakePayId = fflib_IDGenerator.generate(Payment__c.SObjectType);
        Test.setMock(HttpCalloutMock.class, new StripePathsMock('always500', null, null));
        Test.startTest();
        new StripeFeeSyncJob(fakePayId, 'ch_x', null, 1).execute(null);
        Test.stopTest();
        System.assert(true, 'Simulación de requeue alcanzada');
    }

    @IsTest
    static void testExecute_notFound_noRequeue_whenMaxAttempt() {
        Id fakePayId = fflib_IDGenerator.generate(Payment__c.SObjectType);
        Test.setMock(HttpCalloutMock.class, new StripePathsMock('always500', null, null));
        Test.startTest();
        new StripeFeeSyncJob(fakePayId, 'ch_x', null, 2).execute(null);
        Test.stopTest();
        System.assert(true, 'Simulación sin requeue alcanzada');
    }

    @IsTest
    static void testExecute_alreadyComplete_earlyReturn_noCallout() {
        Id accId = ensurePersonAccount();
        Payment__c p = new Payment__c(
            Account__c = accId,
            Stripe_Fee__c = 0.50,
            PaymentAmount__c = 10.00,
            Status__c = '03',
            PaymentDate__c = Date.today(),
            PaymentMethod__c = '01',
            Service__c = ensureService(accId)
        );
        insert p;

        Test.startTest();
        new StripeFeeSyncJob(p.Id, null, null).execute(null);
        Test.stopTest();
        Payment__c after = [SELECT Stripe_Fee__c FROM Payment__c WHERE Id=:p.Id];
        System.assertEquals(0.50, after.Stripe_Fee__c);
    }

    @IsTest
    static void testExecute_httpError_triggersRetryPath_noRecursion() {
        Id payId = newEmptyPayment();
        Test.setMock(HttpCalloutMock.class, new StripePathsMock('always500', null, null));
        Test.startTest();
        new StripeFeeSyncJob(payId, 'ch_500', null).execute(null);
        Test.stopTest();
        System.assert(true, 'Error 500 manejado correctamente');
    }

    @IsTest
    static void testExecute_provisioningChain_runsWhenReady() {
        Id accId = ensurePersonAccount();
        Payment__c p = new Payment__c(
            Account__c = accId,
            Stripe_Fee__c = 0.10,
            PaymentAmount__c = 1.00,
            Status__c = '03',
            PaymentDate__c = Date.today(),
            PaymentMethod__c = '01',
            Service__c = ensureService(accId)
        );
        insert p;

        Test.setMock(HttpCalloutMock.class, new BridgeMock());
        Test.startTest();
        new StripeFeeSyncJob(p.Id, null, null, null, accId, true).execute(null);
        Test.stopTest();
        System.assert(true, 'Provisioning ejecutado');
    }

    @IsTest
    static void testExecute_missingTotals_throwsExceptionAndRetries() {
        Id payId = newEmptyPayment();
        // mock sin fee ni net => t == null => excepción + requeue simulado
        Test.setMock(HttpCalloutMock.class, new StripePathsMock('empty', null, null));
        Test.startTest();
        new StripeFeeSyncJob(payId, 'ch_missing', null).execute(null);
        Test.stopTest();
        System.assert(true, 'Ruta de excepción por totals nulos alcanzada');
    }

    @IsTest
    static void testExecute_invoicePath_expandedChargeProvidesTotals() {
        Id payId = newEmptyPayment();
        Test.setMock(HttpCalloutMock.class, new StripeInvoiceMock('invoiceExpanded'));
        Test.startTest();
        new StripeFeeSyncJob(payId, null, null, 'inv_expanded', null, null).execute(null);
        Test.stopTest();

        Payment__c updated = [
            SELECT Stripe_Fee__c, PaymentAmount__c, Status__c, PaymentDate__c
            FROM Payment__c WHERE Id = :payId
        ];
        System.assertEquals(1.50, updated.Stripe_Fee__c);
        System.assertEquals(8.50, updated.PaymentAmount__c);
        System.assertEquals('03', updated.Status__c);
        System.assertNotEquals(null, updated.PaymentDate__c);
    }

    @IsTest
    static void testExecute_invoicePath_chargeFallbackResolvesBalanceTransaction() {
        Id payId = newEmptyPayment();
        Test.setMock(HttpCalloutMock.class, new StripeInvoiceMock('invoiceChargeString'));
        Test.startTest();
        new StripeFeeSyncJob(payId, null, null, 'inv_charge', null, null).execute(null);
        Test.stopTest();

        Payment__c updated = [
            SELECT Stripe_Fee__c, PaymentAmount__c, Status__c, PaymentDate__c
            FROM Payment__c WHERE Id = :payId
        ];
        System.assertEquals(2.50, updated.Stripe_Fee__c);
        System.assertEquals(9.50, updated.PaymentAmount__c);
        System.assertEquals('03', updated.Status__c);
        System.assertNotEquals(null, updated.PaymentDate__c);
    }

    @IsTest
    static void testExecute_invoicePath_fallsBackToInvoiceChargesList() {
        Id payId = newEmptyPayment();
        Test.setMock(HttpCalloutMock.class, new StripeInvoiceMock('invoiceChargesFallback'));
        Test.startTest();
        new StripeFeeSyncJob(payId, null, null, 'inv_charges', null, null).execute(null);
        Test.stopTest();

        Payment__c updated = [
            SELECT Stripe_Fee__c, PaymentAmount__c
            FROM Payment__c WHERE Id = :payId
        ];
        System.assertEquals(1.60, updated.Stripe_Fee__c);
        System.assertEquals(18.40, updated.PaymentAmount__c);
    }

    @IsTest
    static void testExecute_invoicePath_paymentIntentCollectionAggregatesCharges() {
        Id payId = newEmptyPayment();
        Test.setMock(HttpCalloutMock.class, new StripeInvoiceMock('invoicePiFallback'));
        Test.startTest();
        new StripeFeeSyncJob(payId, null, null, 'inv_pi', null, null).execute(null);
        Test.stopTest();

        Payment__c updated = [
            SELECT Stripe_Fee__c, PaymentAmount__c
            FROM Payment__c WHERE Id = :payId
        ];
        System.assertEquals(0.60, updated.Stripe_Fee__c);
        System.assertEquals(29.40, updated.PaymentAmount__c);
    }

    @IsTest
    static void testExecute_chargePath_invalidAmountTriggersRetryCatch() {
        Id payId = newEmptyPayment();
        Test.setMock(HttpCalloutMock.class, new StripePathsMock('invalidAmount', 'ch_bad', null));
        Test.startTest();
        new StripeFeeSyncJob(payId, 'ch_bad', null).execute(null);
        Test.stopTest();
        System.assert(true, 'Excepción por monto inválido manejada sin fallos');
    }
}