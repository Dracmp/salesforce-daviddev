@IsTest
public class StripeWebhookTest {

    private static final String REAL_PRICE_ID = 'price_1LGVrfKMVTFwDTx7OomKs31P';

    private class SelfApiMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(204);
            return res;
        }
    }
    
    private class NoOpSelfApiMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(204);                    // vuestra API suele devolver 204
            res.setHeader('Content-Type','application/json');
            res.setBody('');                           // sin cuerpo
            return res;
        }
    }

    // Stubs ligeros para evitar cascadas en tests
    private class PaymentServiceStub implements PaymentService.PaymentServiceInterface {
        public Payment__c newPayment(PaymentService.PaymentDTO dto) { return new Payment__c(); }
        public List<Payment__c> newPayments(List<PaymentService.PaymentDTO> dtos) { return new List<Payment__c>(); }
        public Map<String,Object> createAndCommit(PaymentService.PaymentDTO dto) {
            return new Map<String,Object>{ 'success' => true, 'paymentIds' => new List<Id>() };
        }
        public Map<String,Object> createAndCommit(List<PaymentService.PaymentDTO> dtos) {
            return new Map<String,Object>{ 'success' => true, 'paymentIds' => new List<Id>() };
        }
    }

    private class PedidoServiceStub implements RevisoPedidoService.RevisoPedidoServiceInterface {
        public RevisoPedido__c newPedido(RevisoPedidoService.CreationRevisoDTO dto) {
            return buildStubPedido(dto);
        }
        public List<RevisoPedido__c> newPedidos(List<RevisoPedidoService.CreationRevisoDTO> dtos) {
            List<RevisoPedido__c> out = new List<RevisoPedido__c>();
            if (dtos != null) {
                for (RevisoPedidoService.CreationRevisoDTO dto : dtos) {
                    out.add(buildStubPedido(dto));
                }
            }
            return out;
        }
        public Map<String,Object> createAndCommit(RevisoPedidoService.CreationRevisoDTO dto) {
            RevisoPedido__c ped = buildStubPedido(dto);
            insert ped;
            return new Map<String,Object>{ 'success' => true, 'pedidoIds' => new List<Id>{ ped.Id } };
        }
        public Map<String,Object> createAndCommit(List<RevisoPedidoService.CreationRevisoDTO> dtos) {
            List<Id> ids = new List<Id>();
            if (dtos != null) {
                for (RevisoPedidoService.CreationRevisoDTO dto : dtos) {
                    RevisoPedido__c ped = buildStubPedido(dto);
                    insert ped;
                    ids.add(ped.Id);
                }
            }
            return new Map<String,Object>{ 'success' => true, 'pedidoIds' => ids };
        }
        private RevisoPedido__c buildStubPedido(RevisoPedidoService.CreationRevisoDTO dto) {
            return new RevisoPedido__c(
                Name = 'Pedido Stub',
                Clase_Servicio__c = dto != null && dto.claseServicio != null ? dto.claseServicio : 'IP',
                Departamento__c = '1 - Barcelona',
                SituacionPago__c = 'Cobrado',
                StripeChargeId__c = dto != null ? dto.stripeChargeId : null
            );
        }
    }

    private static String getConfiguredSigningSecret() {
        String developerName = StripeWebhook.resolveSettingsDeveloperName();
        StripeSettings__mdt settings = StripeSettings__mdt.getInstance(developerName);
        System.assertNotEquals(null, settings, 'Stripe settings metadata no encontrada para ' + developerName);
        System.assertNotEquals(null, settings.WebhookSigningSecret__c,
            'Stripe signing secret no configurado en la metadata para ' + developerName);
        return settings.WebhookSigningSecret__c;
    }

    private class TestData {
        Id     accId;
        Id     contactId;
        String email;
        Id     oppId;

        TestData() {
            Id paRT = Schema.SObjectType.Account
                          .getRecordTypeInfosByDeveloperName()
                          .get('PersonAccount').getRecordTypeId();
            Account pa = new Account(
                RecordTypeId  = paRT,
                FirstName     = 'Ana',
                LastName      = 'Tester',
                PersonEmail   = 'ana.' + String.valueOf(Math.random()).substring(2,6) + '@test.com',
                StripeId__pc  = 'cus_TEST',
                CampmanyPremiumUser__pc = 'Active'
            );
            insert pa;
            accId     = pa.Id;
            contactId = pa.PersonContactId;
            email     = pa.PersonEmail;

            Opportunity opp = new Opportunity(
                Name='Test Opp',
                StageName='Qualification',
                CloseDate=Date.today().addDays(5),
                AccountId=pa.Id
            );
            insert opp;
            oppId = opp.Id;

            Product2 prod = new Product2(Name='Prod Test', IsActive=true);
            insert prod;

            Id stdPbId = Test.getStandardPricebookId();
            insert new PricebookEntry(
                Pricebook2Id = stdPbId,
                Product2Id   = prod.Id,
                UnitPrice    = 20,
                IsActive     = true
            );

            Pricebook2 pb = new Pricebook2(Name='PB Test', IsActive=true);
            insert pb;

            PricebookEntry pbe = new PricebookEntry(
                Pricebook2Id     = pb.Id,
                Product2Id       = prod.Id,
                UnitPrice        = 20,
                IsActive         = true,
                StripePriceId__c = REAL_PRICE_ID
            );
            insert pbe;

            insert new OpportunityLineItem(
                OpportunityId    = opp.Id,
                PricebookEntryId = pbe.Id,
                Quantity         = 1,
                TotalPrice       = 20
            );
        }
    }

    private static String evtInvoicePaid(Id oppId, Boolean renewal){
        // data.object (forma "real" de Stripe)
        Map<String,Object> obj = new Map<String,Object>{
            'customer'     => 'cus_TEST',
            'subscription' => 'sub_TEST',
            'amount_paid'  => 2000,
            'lines' => new Map<String,Object>{
                'data' => new List<Object>{
                    new Map<String,Object>{
                        'metadata' => new Map<String,Object>{ 'opportunity_id' => oppId },
                        'price'    => new Map<String,Object>{ 'id' => REAL_PRICE_ID }
                    }
                }
            }
        };
        if (!renewal) obj.put('charge','ch_TEST');                    
        if (renewal)  obj.put('billing_reason','subscription_cycle');  

        Map<String,Object> evt = new Map<String,Object>{
            'type' => 'invoice.paid',
            'data' => new Map<String,Object>{ 'object' => obj },
            'customer'     => obj.get('customer'),
            'subscription' => obj.get('subscription'),
            'amount_paid'  => obj.get('amount_paid'),
            'lines'        => obj.get('lines')
        };
        if (obj.containsKey('charge'))         evt.put('charge', obj.get('charge'));
        if (obj.containsKey('billing_reason')) evt.put('billing_reason', obj.get('billing_reason'));

        return JSON.serialize(evt);
    }

    private static final String evtRefund =
        '{"type":"charge.refunded","data":{"object":{"id":"ch_TEST"}}}';
    private static final String evtSubDel =
        '{"type":"customer.subscription.deleted","data":{"object":{"id":"sub_TEST","customer":"cus_TEST"}}}';

    private static Account newPersonAccount() {
        Id paRT = Schema.SObjectType.Account
            .getRecordTypeInfosByDeveloperName()
            .get('PersonAccount')
            .getRecordTypeId();

        Account pa = new Account(
            RecordTypeId = paRT,
            FirstName    = 'Test',
            LastName     = 'PA ' + String.valueOf(Math.random()).substring(2, 6),
            PersonEmail  = 'pa+' + String.valueOf(Math.random()).substring(2, 6) + '@test.com'
        );
        insert pa;
        return pa;
    }

    private static void callWebhook(String json){
        RestContext.request  = new RestRequest();
        RestContext.response = new RestResponse();
        RestContext.request.requestURI  = '/services/apexrest/StripeWebhook';
        RestContext.request.httpMethod  = 'POST';
        RestContext.request.addHeader('Content-Type','application/json');

        Long timestamp = Datetime.now().getTime() / 1000;
        String signedPayload = String.valueOf(timestamp) + '.' + json;

        String signingSecret = getConfiguredSigningSecret();
        Blob mac = StripeSignatureUtil.computeHmacSha256(
            Blob.valueOf(signingSecret),
            Blob.valueOf(signedPayload)
        );
        String signature = EncodingUtil.convertToHex(mac);

        RestContext.request.addHeader('Stripe-Signature', 't=' + timestamp + ',v1=' + signature);
        RestContext.request.requestBody = Blob.valueOf(json);

        StripeWebhook.setSigningSecretForTest(null);
        StripeWebhook.handle();
        System.assertEquals(200, RestContext.response.statusCode, 'Webhook debe responder 200');
    }

    @IsTest
    static void testInvoicePaidAndRenewal(){
        TestData t = new TestData();

        // Evita cascadas complejas en test usando stubs ligeros
        StripeEventService.paymentSrv = new PaymentServiceStub();
        StripeEventService.pedidoSrv  = new PedidoServiceStub();

        update new Opportunity(
            Id        = t.oppId,
            StageName = 'Closed Won',
            CloseDate = Date.today()
        );
        Test.setMock(HttpCalloutMock.class, new NoOpSelfApiMock());

        Test.startTest();
        callWebhook(evtInvoicePaid(t.oppId,  true));
        Test.stopTest();

        Opportunity opp = [
            SELECT StageName, IsClosed,
                   (SELECT Id FROM OpportunityLineItems)
            FROM Opportunity WHERE Id=:t.oppId
        ];
        System.assertEquals('Closed Won', opp.StageName, 'Debe quedar cerrada a Won');
        System.assert(opp.IsClosed, 'Opp debe estar cerrada');
        System.assertEquals(2, opp.OpportunityLineItems.size(),
            'Debe haber 2 OLI (inicial + renovación)');

    }


    @IsTest
    static void testChargeRefunded(){
        TestData t = new TestData();

        RevisoPedido__c rp = new RevisoPedido__c(
            Name='Pedido',
            PersonAccount__c=t.contactId,
            Oportunidad__c=t.oppId,
            StripeChargeId__c='ch_TEST',
            SituacionPago__c='Cobrado'
        );
        insert rp;

        Test.setMock(HttpCalloutMock.class, new SelfApiMock()); 
        Test.startTest();
        callWebhook(evtRefund);
        Test.stopTest();

        rp = [SELECT SituacionPago__c FROM RevisoPedido__c WHERE Id=:rp.Id];
        System.assertEquals('Devuelto', rp.SituacionPago__c);
    }

    @IsTest
    static void testSubscriptionDeleted(){
        TestData t = new TestData();

        insert new StripeSubscription__c(StripeId__c='sub_OTHER', AccountId__c=t.accId);
        insert new StripeSubscription__c(StripeId__c='sub_TEST',  AccountId__c=t.accId);

        Test.setMock(HttpCalloutMock.class, new SelfApiMock());
        Test.startTest();
        callWebhook(evtSubDel);
        Test.stopTest();

        StripeSubscription__c cancel = [
            SELECT EndDate__c
            FROM StripeSubscription__c
            WHERE StripeId__c='sub_TEST'
            LIMIT 1
        ];
        System.assertNotEquals(null, cancel.EndDate__c, 'La suscripción cancelada debe tener EndDate__c');

        Account acc = [SELECT CampmanyPremiumUser__pc FROM Account WHERE Id=:t.accId];
        System.assertEquals('Active', acc.CampmanyPremiumUser__pc,
            'Debe permanecer Active si hay otra suscripción activa');
    }

    @IsTest
    static void testProcessorInfersRefundFromFlag() {
        Account acc = newPersonAccount();
        RevisoPedido__c pedido = new RevisoPedido__c(
            Name = 'Pedido flag',
            StripeChargeId__c = 'ch_flag',
            SituacionPago__c = 'Cobrado'
        );
        insert pedido;

        Payment__c pay = new Payment__c(
            Account__c = acc.Id,
            Pedido__c = pedido.Id,
            Status__c = '03',
            Reviso_Status__c = 'Pago procesado en Reviso',
            PaymentAmount__c = 10,
            PaymentMethod__c = '01'
        );
        insert pay;

        Map<String,Object> payload = new Map<String,Object>{
            'data' => new Map<String,Object>{
                'object' => new Map<String,Object>{
                    'object' => 'charge',
                    'id' => 'ch_flag',
                    'refunded' => true
                }
            }
        };

        Test.startTest();
        new StripeWebhookProcessor(JSON.serialize(payload)).execute(null);
        Test.stopTest();

        Payment__c updated = [
            SELECT Rectified__c
            FROM Payment__c
            WHERE Id = :pay.Id
        ];
        System.assertEquals(true, updated.Rectified__c,
            'Debe marcar rectificado al inferir charge.refunded por refunded=true.');
    }

    @IsTest
    static void testProcessorInfersDeletedSubscription() {
        Account acc = new Account(Name = 'Biz Inferred');
        insert acc;

        StripeSubscription__c sub = new StripeSubscription__c(
            StripeId__c = 'sub_del_inferred',
            AccountId__c = acc.Id
        );
        insert sub;

        Map<String,Object> payload = new Map<String,Object>{
            'object' => new Map<String,Object>{
                'object' => 'subscription',
                'id' => 'sub_del_inferred',
                'customer' => 'cus_del_inferred',
                'deleted' => true
            }
        };

        Test.startTest();
        new StripeWebhookProcessor(JSON.serialize(payload)).execute(null);
        Test.stopTest();

        StripeSubscription__c refreshedSub = [
            SELECT EndDate__c
            FROM StripeSubscription__c
            WHERE Id = :sub.Id
        ];
        System.assertNotEquals(null, refreshedSub.EndDate__c,
            'La suscripción inferida debe marcarse como terminada.');
    }

    @IsTest
    static void testInvalidSignatureIsRejected(){
        String payload = '{"type":"invoice.paid","data":{"object":{}}}';

        RestContext.request  = new RestRequest();
        RestContext.response = new RestResponse();
        RestContext.request.requestURI  = '/services/apexrest/StripeWebhook';
        RestContext.request.httpMethod  = 'POST';
        RestContext.request.addHeader('Content-Type','application/json');

        Long timestamp = Datetime.now().getTime() / 1000;
        RestContext.request.addHeader('Stripe-Signature', 't=' + timestamp + ',v1=invalid');
        RestContext.request.requestBody = Blob.valueOf(payload);
        StripeWebhook.setSigningSecretForTest(null);
        StripeWebhook.handle();

        System.assertEquals(400, RestContext.response.statusCode,
            'Firma inválida debe responder 400');
    }

    @IsTest
    static void testProcessorReportsErrorViaEmail_synchronous(){
        StripeIntegrationError.setRecipients('qa-alerts@example.com');

        Integer before = Limits.getEmailInvocations();

        try {
            new StripeWebhookProcessor('not-json').execute(null);
            System.assert(false, 'Debía lanzar excepción de parseo');
        } catch (Exception expected) {
        }

        Integer after = Limits.getEmailInvocations();
        System.assertEquals(before + 1, after,
            'Debe enviarse un correo por error de parseo en el processor');

        StripeIntegrationError.setRecipients('incidencias@campmanyabogados.com');
    }
}