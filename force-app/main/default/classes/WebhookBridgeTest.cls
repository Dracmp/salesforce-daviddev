@IsTest
private class WebhookBridgeTest {

    private class BridgeMock implements HttpCalloutMock {
        private final Id expectedAccount;
        private final Boolean expectedEnable;

        BridgeMock(Id accountId, Boolean enable) {
            expectedAccount = accountId;
            expectedEnable  = enable;
        }

        public HTTPResponse respond(HTTPRequest req) {
            System.assertEquals('callout:SF_SELF_API/services/apexrest/internal/provisioning', req.getEndpoint());
            System.assertEquals('application/json', req.getHeader('Content-Type'));
            System.assertEquals('REPLACE_WITH_INTERNAL_TOKEN', req.getHeader('X-Internal-Token'));

            Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(req.getBody());
            System.assertEquals(String.valueOf(expectedAccount), (String) payload.get('accountId'));
            System.assertEquals(expectedEnable, (Boolean) payload.get('enable'));

            HttpResponse res = new HttpResponse();
            res.setStatusCode(204);
            res.setBody('{}');
            return res;
        }
    }

    private class ErrorMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('{"error":"something broke"}');
            return res;
        }
    }

    private class NullResponseMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            return null;
        }
    }

    private class ThrowingMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Mock callout failure');
        }
    }

    private class DummyQueueable implements Queueable {
        public void execute(QueueableContext qc) {}
    }

    @IsTest
    static void testBridgeEnqueuesCallout() {
        Id accountId = Id.valueOf('001000000000001AAA');

        Test.setMock(HttpCalloutMock.class, new BridgeMock(accountId, true));

        Test.startTest();
        WebhookBridge.enqueueAsApi(accountId, true);
        Test.stopTest();
    }

    @IsTest
    static void testBridgeHandlesDisablePayload() {
        Id accountId = Id.valueOf('001000000000002AAA');

        Test.setMock(HttpCalloutMock.class, new BridgeMock(accountId, false));

        Test.startTest();
        WebhookBridge.enqueueAsApi(accountId, false);
        Test.stopTest();
    }

    @IsTest
    static void testExecuteProvisioning_handlesErrorResponseGracefully() {
        Id accountId = Id.valueOf('001000000000003AAA');
        Test.setMock(HttpCalloutMock.class, new ErrorMock());

        Test.startTest();
        WebhookBridge.executeProvisioning(accountId, true);
        Test.stopTest();
    }

    @IsTest
    static void testExecuteProvisioning_propagatesCalloutException() {
        Id accountId = Id.valueOf('001000000000005AAA');
        Test.setMock(HttpCalloutMock.class, new ThrowingMock());

        Boolean threw = false;
        Test.startTest();
        try {
            WebhookBridge.executeProvisioning(accountId, true);
        } catch (Exception ex) {
            threw = true;
        }
        Test.stopTest();
        System.assertEquals(true, threw, 'Se esperaba una excepcion de callout');
    }

    @IsTest
    static void testRunOrEnqueue_respectsQueueLimitAndUsesFuture() {
        Id accountId = Id.valueOf('001000000000006AAA');
        Test.setMock(HttpCalloutMock.class, new BridgeMock(accountId, true));

        Test.startTest();
        while (Limits.getQueueableJobs() < Limits.getLimitQueueableJobs()) {
            System.enqueueJob(new DummyQueueable());
        }
        WebhookBridge.runOrEnqueue(accountId, true);
        Test.stopTest();
    }

    @IsTest
    static void testRunOrEnqueue_noopWhenAccountNull() {
        Test.startTest();
        WebhookBridge.runOrEnqueue(null, true);
        WebhookBridge.enqueueAsApi(null, false);
        WebhookBridge.executeProvisioning(null, true);
        Test.stopTest();
        System.assert(true, 'Las llamadas con cuenta nula no deben fallar');
    }
}