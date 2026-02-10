@IsTest
private class StripeEventServiceTest {
    
    private class BridgeMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(204);
            res.setBody('{}');
            return res;
        }
    }

    // Mock que evita encolar StripeFeeSyncJob devolviendo success=false siempre
    private class PaymentServiceNoQueueMock implements PaymentService.PaymentServiceInterface {
        public Payment__c newPayment(PaymentService.PaymentDTO dto) {
            return null;
        }
        public List<Payment__c> newPayments(List<PaymentService.PaymentDTO> dtos) {
            return new List<Payment__c>();
        }
        public Map<String, Object> createAndCommit(List<PaymentService.PaymentDTO> dtos) {
            return new Map<String, Object>{
                'success' => false,
                'paymentIds' => new List<Id>()
            };
        }
        // Overload usado por StripeEventService
        public Map<String, Object> createAndCommit(PaymentService.PaymentDTO dto) {
            return new Map<String, Object>{
                'success' => false,
                'paymentIds' => new List<Id>()
            };
        }
    }
    
    private static final String TEST_PRICE_ID = 'plan_Glp0wA5BnMu5rs';
    private static Id stdPbId = Test.getStandardPricebookId();
    
    private static Account newPersonAccount() {
        Id rt = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('PersonAccount').getRecordTypeId();
        Account a = new Account(
            RecordTypeId = rt,
            FirstName    = 'Stripe',
            LastName     = 'Acc',
            PersonEmail  = 'stripe@test.com',
            Province__pc = 'Barcelona'
        );
        insert a;
        return a;
    }
    
    private static Opportunity newOpportunity(Id acctId) {
        Product2 prod = new Product2(Name = 'TestProd', IsActive = true);
        insert prod;
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id     = stdPbId,
            Product2Id       = prod.Id,
            UnitPrice        = 99,
            IsActive         = true,
            StripePriceId__c = TEST_PRICE_ID
        );
        insert pbe;
        
        Opportunity opp = new Opportunity(
            Name      = 'Premium Test',
            AccountId = acctId,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10)
        );
        insert opp;
        
        insert new OpportunityLineItem(
            OpportunityId    = opp.Id,
            PricebookEntryId = pbe.Id,
            Quantity         = 1,
            UnitPrice        = 99
        );
        return opp;
    }
    
    private static Map<String,Object> invoiceMap(Opportunity opp) {
        return new Map<String,Object>{
            'amount_paid' => 6050, // 60.50 €
            'customer'    => 'cus_test',
            'subscription'=> 'sub_test',
            'metadata'    => new Map<String,Object>{ 'opportunity_id'=>opp.Id },
            'charge'      => 'ch_test'
        };
    }
    
    @IsTest
    static void testHandleInvoicePaid_FirstPayment() {
        Account acc = newPersonAccount();
        Opportunity opp = newOpportunity(acc.Id);
        
        StripeEventService.paymentSrv = new PaymentServiceNoQueueMock();
        Test.setMock(HttpCalloutMock.class, new BridgeMock());
        // Sin start/stop: no ejecutamos colas residuales
        StripeEventService.handleInvoicePaid(invoiceMap(opp));
        
        RevisoPedido__c pedido = [
            SELECT Precio__c
            FROM   RevisoPedido__c
            WHERE  Oportunidad__c = :opp.Id
            LIMIT  1
        ];
        System.assertEquals(60.50, pedido.Precio__c);
    }
    
    @IsTest
    static void testHandleInvoicePaid_MissingMandatoryData() {
        Account acc = newPersonAccount();
        Opportunity opp = newOpportunity(acc.Id);
        
        Map<String, Object> incomplete = new Map<String, Object>{
            'customer' => 'cus_missing',
            'metadata' => new Map<String, Object>{ 'opportunity_id' => opp.Id }
        };
        
        StripeEventService.paymentSrv = new PaymentServiceNoQueueMock();
        Test.setMock(HttpCalloutMock.class, new BridgeMock());
        Test.startTest();
        StripeEventService.handleInvoicePaid(incomplete);
        Test.stopTest();
        
        Integer pedidos = [SELECT COUNT() FROM RevisoPedido__c WHERE Oportunidad__c = :opp.Id];
        System.assertEquals(0, pedidos);
    }
    
    @IsTest
    static void testHandleInvoicePaid_ClosedOpportunityCreatesLineItem() {
        Account acc = newPersonAccount();
        Opportunity opp = newOpportunity(acc.Id);
        opp.StageName = 'Closed Won';
        update opp;
        
        Integer oliAntes = [SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :opp.Id];
        
        Map<String, Object> invoice = new Map<String, Object>{
            'customer'     => 'cus_closed',
            'subscription' => 'sub_closed',
            'metadata'     => new Map<String, Object>{ 'opportunity_id' => opp.Id },
            'charge'       => 'ch_closed',
            'amount_paid'  => 2420,
            'lines'        => new Map<String, Object>{
                'data' => new List<Object>{
                    new Map<String, Object>{
                        'price' => new Map<String, Object>{ 'id' => TEST_PRICE_ID }
                    }
                }
            }
        };
        
        StripeEventService.paymentSrv = new PaymentServiceNoQueueMock();
        Test.setMock(HttpCalloutMock.class, new BridgeMock());
        StripeEventService.handleInvoicePaid(invoice);
        
        Integer oliDespues = [SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :opp.Id];
        System.assertEquals(oliAntes + 1, oliDespues);
    }
    
    @IsTest
    static void testHandleChargeRefunded() {
        RevisoPedido__c pedido = new RevisoPedido__c(
            Name='Refund', StripeChargeId__c = 'ch_ref', SituacionPago__c='Cobrado');
        insert pedido;
        Account acc = newPersonAccount();
        Payment__c payment = new Payment__c(
            Account__c       = acc.Id,
            Pedido__c        = pedido.Id,
            PaymentAmount__c = 100,
            Status__c        = '03',
            Reviso_Status__c = 'Pago procesado en Reviso'
        );
        insert payment;
        
        Test.setMock(HttpCalloutMock.class, new BridgeMock());
        Test.startTest();
        StripeEventService.handleChargeRefunded(
            new Map<String,Object>{
                'type' => 'charge.refunded',
                'data' => new Map<String,Object>{
                    'object' => new Map<String,Object>{ 'id' => 'ch_ref' }
                }
            }
        );
        Test.stopTest();
        
        pedido = [SELECT SituacionPago__c FROM RevisoPedido__c WHERE Id=:pedido.Id];
        System.assertEquals('Devuelto', pedido.SituacionPago__c);
        
        Payment__c updatedPayment = [
            SELECT Status__c, Rectified__c, Reviso_Status__c
            FROM Payment__c
            WHERE Id=:payment.Id
        ];
        System.assertEquals(true, updatedPayment.Rectified__c);
        System.assertEquals('Pago procesado en Reviso', updatedPayment.Reviso_Status__c);
    }
    
    @IsTest
    static void testHandleChargeDisputeClosed() {
        RevisoPedido__c pedido = new RevisoPedido__c(
            Name='Dispute', StripeChargeId__c = 'ch_dispute', SituacionPago__c='Cobrado');
        insert pedido;
        Account acc = newPersonAccount();
        Payment__c payment = new Payment__c(
            Account__c       = acc.Id,
            Pedido__c        = pedido.Id,
            PaymentAmount__c = 150,
            Status__c        = '03',
            Reviso_Status__c = 'Pago procesado en Reviso'
        );
        insert payment;
        
        TriggerBase.bypass('Payment__c');
        Test.startTest();
        StripeEventService.handleChargeDisputeClosed(
            new Map<String,Object>{
                'type' => 'charge.dispute.closed',
                'data' => new Map<String,Object>{
                    'object' => new Map<String,Object>{
                        'charge' => 'ch_dispute',
                        'balance_transactions' => new List<Object>{
                            new Map<String,Object>{ 'fee' => 2000 }
                        }
                    }
                }
            }
        );
        Test.stopTest();
        TriggerBase.clearBypass('Payment__c');
        
        payment = [
            SELECT Status__c, Rectified__c, Stripe_Dispute_Fee__c, Reviso_Status__c
            FROM Payment__c
            WHERE Id=:payment.Id
        ];
        System.assertEquals(true, payment.Rectified__c);
        System.assertEquals('Pago procesado en Reviso', payment.Reviso_Status__c);
        System.assertEquals(20, payment.Stripe_Dispute_Fee__c);
    }
    
    @IsTest
    static void testHandleSubscriptionDeleted() {
        Account acc = newPersonAccount();  acc.StripeId__pc = 'cus_del';  update acc;
        StripeSubscription__c sub = new StripeSubscription__c(
            AccountId__c = acc.Id, StripeId__c='sub_del');
        insert sub;
        
        Test.setMock(HttpCalloutMock.class, new BridgeMock());
        Test.startTest();
        StripeEventService.handleSubscriptionDeleted(
            new Map<String,Object>{ 'id'=>'sub_del', 'customer'=>'cus_del' }
        );
        Test.stopTest();
        
        sub = [SELECT EndDate__c FROM StripeSubscription__c WHERE Id=:sub.Id];
        System.assertNotEquals(null, sub.EndDate__c);
    }
    
    @IsTest
    static void testHandleInvoicePaid_UsesPricingPriceDetails() {
        Account acc = newPersonAccount();
        Opportunity opp = newOpportunity(acc.Id);
        
        Map<String, Object> priceMap = new Map<String, Object>{
            'metadata' => new Map<String, Object>{ 'title' => 'Plan Pricing' }
        };
        
        Map<String, Object> pricingMap = new Map<String, Object>{
            'price_details' => new Map<String, Object>{ 'price' => TEST_PRICE_ID }
        };
        
        Map<String, Object> line = new Map<String, Object>{
            'price'    => priceMap,
            'pricing'  => pricingMap,
            'metadata' => new Map<String, Object>{ 'opportunity_id' => opp.Id }
        };
        
        Map<String, Object> invoice = new Map<String, Object>{
            'customer'     => 'cus_pricing_branch',
            'subscription' => 'sub_pricing_branch',
            'charge'       => 'ch_pricing_branch',
            'amount_paid'  => 1210,
            'lines'        => new Map<String, Object>{ 'data' => new List<Object>{ line } }
        };
        
        StripeEventService.paymentSrv = new PaymentServiceNoQueueMock();
        Test.setMock(HttpCalloutMock.class, new BridgeMock());
        StripeEventService.handleInvoicePaid(invoice);
        
        StripeSubscription__c createdSub = [
            SELECT PlanName__c, StartDate__c, NextRenewalDate__c
            FROM   StripeSubscription__c
            WHERE  StripeId__c = 'sub_pricing_branch'
            LIMIT  1
        ];
        
        System.assertEquals('Plan Pricing', createdSub.PlanName__c);
    }
    
    @IsTest
    static void testHandleInvoicePaid_UsesParentMetadata() {
        Account acc = newPersonAccount();
        Opportunity opp = newOpportunity(acc.Id);
        
        Datetime start   = Datetime.now();
        Datetime endTime = start.addDays(30);
        
        Map<String, Object> invoice = new Map<String, Object>{
            'customer'     => 'cus_parent_branch',
            'subscription' => 'sub_parent_branch',
            'charge'       => 'ch_parent_branch',
            'amount_paid'  => 2420,
            'parent'       => new Map<String, Object>{
                'subscription_details' => new Map<String, Object>{
                    'metadata' => new Map<String, Object>{ 'opportunity_id' => opp.Id }
                }
            },
            'lines'        => new Map<String, Object>{
                'data' => new List<Object>{
                    new Map<String, Object>{
                        'price'  => new Map<String, Object>{ 'id' => TEST_PRICE_ID },
                        'period' => new Map<String, Object>{
                            'start' => start.getTime() / 1000,
                            'end'   => endTime.getTime() / 1000
                        }
                    }
                }
            }
        };
        
        StripeEventService.paymentSrv = new PaymentServiceNoQueueMock();
        Test.setMock(HttpCalloutMock.class, new BridgeMock());
        StripeEventService.handleInvoicePaid(invoice);
        
        Integer pedidos = [SELECT COUNT() FROM RevisoPedido__c WHERE Oportunidad__c = :opp.Id];
        System.assertEquals(1, pedidos);
    }
    
    @IsTest
    static void testHandleInvoicePaid_UsesLineMetadata() {
        Account acc = newPersonAccount();
        Opportunity opp = newOpportunity(acc.Id);
        
        Map<String, Object> invoice = new Map<String, Object>{
            'customer'     => 'cus_line_branch',
            'subscription' => 'sub_line_branch',
            'charge'       => 'ch_line_branch',
            'amount_paid'  => 1210,
            'lines'        => new Map<String, Object>{
                'data' => new List<Object>{
                    new Map<String, Object>{
                        'price'    => new Map<String, Object>{ 'id' => TEST_PRICE_ID },
                        'metadata' => new Map<String, Object>{ 'opportunity_id' => opp.Id }
                    }
                }
            }
        };
        
        StripeEventService.paymentSrv = new PaymentServiceNoQueueMock();
        Test.setMock(HttpCalloutMock.class, new BridgeMock());
        StripeEventService.handleInvoicePaid(invoice);
        
        StripeSubscription__c sub = [
            SELECT StripeId__c
            FROM   StripeSubscription__c
            WHERE  StripeId__c = 'sub_line_branch'
            LIMIT  1
        ];
        System.assertEquals('sub_line_branch', sub.StripeId__c);
    }
}