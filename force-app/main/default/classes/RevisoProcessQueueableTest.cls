@IsTest
public with sharing class RevisoProcessQueueableTest {
    
    @TestSetup
    static void setupData() {
        Id rtAcct;
        try {
            rtAcct = Schema.SObjectType.Account
                .getRecordTypeInfosByName().get('Persona física')
                .getRecordTypeId();
        } catch (Exception e) {}
        
        Account acct = new Account(
            FirstName='Test',
            LastName='Cliente',
            PersonMailingStreet='C/ Falsa 123',
            PersonMailingCity='Barcelona',
            PersonMailingPostalCode='08001',
            PersonMailingCountry='España',
            PersonEmail='cliente@test.com',
            Phone='600123456',
            DNI__pc='X1234567Y'
        );
        if (rtAcct != null) acct.RecordTypeId = rtAcct;
        insert acct;
        
        User lawyer = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        
        Opportunity opp = new Opportunity(
            Name='Opp Test',
            StageName='Prospecting',
            CloseDate=Date.today().addDays(10)
        );
        insert opp;
        
        Services__c svc = new Services__c(
            Precio__c=150,
            ContractLawyer__c=lawyer.Id,
            Oportunidad__c=opp.Id
        );
        insert svc;
        
        RevisoPedido__c pedido = new RevisoPedido__c(
            Clase_Servicio__c='IP',
            Departamento__c='1 - Barcelona'
        );
        insert pedido;
        
        insert new Payment__c(
            Pedido__c=pedido.Id,
            Account__c=acct.Id,
            Service__c=svc.Id,
            PaymentAmount__c=181.50,
            PaymentDate__c=Date.today(),
            PaymentMethod__c='01'
        );
    }
    
    
    private class SuccessfulRevisoMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type','application/json');
            String ep = req.getEndpoint();
            
            if (ep.contains('/customers')) {
                res.setBody('{"customerNumber":12345}');
                res.setStatusCode(201);
            } else if (ep.contains('/v2/invoices/drafts')) {
                res.setBody('{"id":"DRAFT1"}');
                res.setStatusCode(201);
            } else if (ep.contains('/v2/invoices/booked')) {
                res.setBody('{"bookedInvoiceNumber":10,"displayInvoiceNumber":"INV10"}');
                res.setStatusCode(200);
            } else if (ep.contains('/vouchers/drafts/customer-payments')) {
                res.setBody('{"voucherId":"V1"}');
                res.setStatusCode(200);
            } else if (ep.contains('/vouchers/booked')) {
                res.setBody('[]');
                res.setStatusCode(200);
            } else {
                res.setBody('{}');
                res.setStatusCode(200);
            }
            return res;
        }
    }
    
    private class InvoiceFailureMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type','application/json');
            String ep = req.getEndpoint();
            
            if (ep.contains('/customers')) {
                res.setBody('{"customerNumber":12345}');
                res.setStatusCode(201);
            } else if (ep.contains('/v2/invoices/drafts')) {
                res.setBody('{"error":"Invoice creation failed"}');
                res.setStatusCode(400);
            } else {
                res.setBody('{}');
                res.setStatusCode(200);
            }
            return res;
        }
    }
    
    private class MatchPaymentFailureMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type','application/json');
            String ep = req.getEndpoint();
            
            if (ep.contains('/customers')) {
                res.setBody('{"customerNumber":12345}');
                res.setStatusCode(201);
            } else if (ep.contains('/v2/invoices/drafts')) {
                res.setBody('{"id":"DRAFT1"}');
                res.setStatusCode(201);
            } else if (ep.contains('/v2/invoices/booked')) {
                res.setBody('{"bookedInvoiceNumber":10,"displayInvoiceNumber":"INV10"}');
                res.setStatusCode(200);
            } else if (ep.contains('/vouchers/drafts/customer-payments')) {
                res.setBody('{"error":"voucher draft fail"}');
                res.setStatusCode(400);
            } else {
                res.setBody('{}');
                res.setStatusCode(200);
            }
            return res;
        }
    }
    
    
    private static IntegrationRevisoController.PaymentDTO buildDTO() {
        Payment__c pay = [
            SELECT Id,
                   Pedido__c, Pedido__r.Clase_Servicio__c, Pedido__r.Departamento__c,
                   Account__c, Account__r.Name,
                   Account__r.PersonEmail, Account__r.PersonMailingStreet,
                   Account__r.PersonMailingCity, Account__r.PersonMailingPostalCode,
                   Account__r.PersonMailingCountry, Account__r.Phone, Account__r.DNI__pc,
                   Account__r.Customer_Reviso_Number__c,
                   Service__r.Precio__c, Service__r.HonorariosIVA__c,
                   Service__r.ContractLawyer__r.City_custom__c,
                   PaymentAmount__c, PaymentDate__c, PaymentMethod__c,
                   Stripe_Fee__c, Stripe_Dispute_Fee__c,
                   Reviso_Status__c, Reviso_Invoice_Number__c
            FROM Payment__c
            LIMIT 1
        ];
        return new IntegrationRevisoController.PaymentDTO(pay);
    }
    
    
    @IsTest
    static void testQueueable_CreateInvoiceFailure_ThrowsAndIsHandled() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        Test.setMock(HttpCalloutMock.class, new InvoiceFailureMock());
        
        RevisoPedido__c pedidoBefore = [
            SELECT Id, external_id__c, productNumber__c
            FROM RevisoPedido__c
            WHERE Id = :dto.pedidoId
        ];
        
        Test.startTest();
        RevisoProcessQueueable.processInline(dto, false);
        Test.stopTest();
        
        IntegrationResponse last = IntegrationRevisoService.getLastResponse();
        System.assertEquals(false, last != null && last.success);
        
        RevisoPedido__c pedidoAfter = [
            SELECT external_id__c, productNumber__c
            FROM RevisoPedido__c
            WHERE Id = :dto.pedidoId
        ];
        System.assertEquals(
            pedidoBefore.external_id__c + '|' + pedidoBefore.productNumber__c,
            pedidoAfter.external_id__c + '|' + pedidoAfter.productNumber__c
        );
    }
    
    
    @IsTest
    static void testQueueable_MatchPaymentFailure_ThrowsAndIsHandled() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoVoucherId = 'SEED-V1';
        Test.setMock(HttpCalloutMock.class, new MatchPaymentFailureMock());
        
        Test.startTest();
        RevisoProcessQueueable.processInline(dto, false);
        Test.stopTest();
        
        IntegrationResponse last = IntegrationRevisoService.getLastResponse();
        System.assertEquals(false, last != null && last.success);
    }
}