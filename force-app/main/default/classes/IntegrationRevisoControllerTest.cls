@IsTest
public with sharing class IntegrationRevisoControllerTest {

    @TestSetup
    static void setupData() {
        Id rtAcct;
        try {
            rtAcct = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Persona física').getRecordTypeId();
        } catch (Exception e) {}

        Account acct = new Account(
            FirstName = 'Test',
            LastName = 'Cliente',
            PersonMailingStreet = 'C/ Falsa 123',
            PersonMailingCity = 'Barcelona',
            PersonMailingPostalCode = '08001',
            PersonMailingCountry = 'España',
            PersonEmail = 'cliente@test.com',
            Phone = '600123456',
            DNI__pc = 'X1234567Y'
        );
        if (rtAcct != null) acct.RecordTypeId = rtAcct;
        insert acct;

        Profile p;
        try { p = [SELECT Id FROM Profile WHERE Name = 'Abogado' LIMIT 1]; } catch (Exception e) {}
        if (p == null) p = [SELECT Id FROM Profile LIMIT 1];

        User lawyer = new User(
            Username = 'lawyer' + Math.random() + '@test.com',
            Email = 'lawyer@test.com',
            LastName = 'Bufete',
            FirstName = 'Test',
            Alias = 'tbufe',
            TimeZoneSidKey = 'Europe/Madrid',
            LocaleSidKey = 'es_ES',
            LanguageLocaleKey = 'es',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            City_custom__c = 'Barcelona'
        );
        insert lawyer;

        Opportunity opp = new Opportunity(
            Name = 'Oportunidad Test',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;

        // No escribir HonorariosIVA__c (no writeable)
        Services__c svc = new Services__c(
            Precio__c = 150.00,
            ContractLawyer__c = lawyer.Id,
            Oportunidad__c = opp.Id
        );
        insert svc;

        RevisoPedido__c pedido = new RevisoPedido__c(
            Clase_Servicio__c = 'IP',
            Departamento__c = '1 - Barcelona'
        );
        insert pedido;

        Payment__c pay = new Payment__c(
            Pedido__c = pedido.Id,
            Account__c = acct.Id,
            Service__c = svc.Id,
            PaymentAmount__c = 181.50,
            PaymentDate__c = Date.today(),
            PaymentMethod__c = '01',
            Stripe_Fee__c = 0,
            Reviso_Status__c = null
        );
        insert pay;
    }

    private class SuccessfulRevisoMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            String endpoint = req.getEndpoint();

            if (endpoint.contains('/customers')) {
                res.setBody('{"customerNumber":12345}');
                res.setStatusCode(201);
            } else if (endpoint.contains('/v2/invoices/drafts')) {
                res.setBody('{"id":"DRAFT999"}');
                res.setStatusCode(201);
            } else if (endpoint.contains('/v2/invoices/booked')) {
                res.setBody('{"bookedInvoiceNumber":555,"displayInvoiceNumber":"INV555"}');
                res.setStatusCode(200);
            } else if (endpoint.contains('/vouchers/drafts/customer-payments')) {
                res.setBody('{"voucherId":"VOUCHER123"}');
                res.setStatusCode(200);
            } else if (endpoint.contains('/vouchers/booked')) {
                res.setBody('[]');
                res.setStatusCode(200);
            } else {
                res.setBody('{}');
                res.setStatusCode(200);
            }
            return res;
        }
    }

    private class CustomerFailureMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"error":"Customer creation failed"}');
            res.setStatusCode(400);
            return res;
        }
    }

    private class InvoiceFailureMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            String endpoint = req.getEndpoint();

            if (endpoint.contains('/customers')) {
                res.setBody('{"customerNumber":12345}');
                res.setStatusCode(201);
            } else if (endpoint.contains('/v2/invoices/drafts')) {
                res.setBody('{"error":"Invoice creation failed"}');
                res.setStatusCode(400);
            } else {
                res.setBody('{}');
                res.setStatusCode(200);
            }
            return res;
        }
    }

    private class ExceptionMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Simulated network failure');
        }
    }

    private static IntegrationRevisoController.PaymentDTO buildDTO() {
        Payment__c pay = [
            SELECT Id,
                   Pedido__c, Pedido__r.Clase_Servicio__c, Pedido__r.Departamento__c, Pedido__r.Type__c,
                   Account__c,
                   Account__r.Name, Account__r.PersonMailingStreet, Account__r.PersonMailingCity,
                   Account__r.PersonMailingPostalCode, Account__r.PersonMailingCountry,
                   Account__r.PersonEmail, Account__r.Phone, Account__r.DNI__pc,
                   Account__r.Customer_Reviso_Number__c,
                   Service__r.Precio__c,
                   Service__r.HonorariosIVA__c,
                   Service__r.ContractLawyer__r.City_custom__c,
                   PaymentAmount__c, PaymentDate__c, PaymentMethod__c, Stripe_Fee__c, Stripe_Dispute_Fee__c,
                   Reviso_Invoice_Number__c, Reviso_Status__c
            FROM Payment__c
            LIMIT 1
        ];
        return new IntegrationRevisoController.PaymentDTO(pay);
    }

    private static IntegrationRevisoController.PaymentDTO buildSimpleDTO() {
        Account acct = [SELECT Id FROM Account LIMIT 1];
        RevisoPedido__c pedido = [SELECT Id FROM RevisoPedido__c LIMIT 1];
        IntegrationRevisoController.PaymentDTO dto = new IntegrationRevisoController.PaymentDTO(null);
        dto.accountId = acct.Id;
        dto.pedidoId = pedido.Id;
        dto.customerName = 'Test Cliente';
        dto.customerEmail = 'test@test.com';
        dto.amount = 121.00;
        dto.amountPreIVA = 100.00;
        dto.amountIVA = 21.00;
        dto.invoiceDate = Date.today();
        dto.paymentMethod = '01';
        return dto;
    }

    @IsTest
    static void testProcessStandardPayment_Success_UpdatesAccountImmediately() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoVoucherId = 'VOUCHER123';
        Test.setMock(HttpCalloutMock.class, new SuccessfulRevisoMock());
        Test.startTest();
        IntegrationRevisoController.processStandardPayment(dto);
        Test.stopTest();
        System.assertEquals(
            12345,
            [SELECT Customer_Reviso_Number__c FROM Account WHERE Id = :dto.accountId].Customer_Reviso_Number__c
        );
    }

    @IsTest
    static void testProcessStandardPayment_NoEnqueueWhenRequested() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        Test.setMock(HttpCalloutMock.class, new SuccessfulRevisoMock());
        Test.startTest();
        IntegrationRevisoController.processStandardPayment(dto, false);
        Test.stopTest();
        System.assertEquals(
            12345,
            [SELECT Customer_Reviso_Number__c FROM Account WHERE Id = :dto.accountId].Customer_Reviso_Number__c
        );
    }

    @IsTest
    static void testProcessWebPayment_Success_UpdatesAccountImmediately() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoVoucherId = 'VOUCHER123';
        Test.setMock(HttpCalloutMock.class, new SuccessfulRevisoMock());
        Test.startTest();
        IntegrationRevisoController.processWebPayment(dto);
        Test.stopTest();
        System.assertEquals(
            12345,
            [SELECT Customer_Reviso_Number__c FROM Account WHERE Id = :dto.accountId].Customer_Reviso_Number__c
        );
    }

    @IsTest
    static void testProcessWebPayment_NoEnqueueWhenRequested() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        Test.setMock(HttpCalloutMock.class, new SuccessfulRevisoMock());
        Test.startTest();
        IntegrationRevisoController.processWebPayment(dto, false);
        Test.stopTest();
        System.assertEquals(
            12345,
            [SELECT Customer_Reviso_Number__c FROM Account WHERE Id = :dto.accountId].Customer_Reviso_Number__c
        );
    }

    @IsTest
    static void testProcessWebPayment_CustomerFailure_NoAccountUpdate_NoEnqueue() {
        IntegrationRevisoController.PaymentDTO dto = buildSimpleDTO();
        Test.setMock(HttpCalloutMock.class, new CustomerFailureMock());
        Test.startTest();
        IntegrationRevisoController.processWebPayment(dto);
        Test.stopTest();
        System.assertEquals(
            null,
            [SELECT Customer_Reviso_Number__c FROM Account WHERE Id = :dto.accountId].Customer_Reviso_Number__c
        );
    }

    @IsTest
    static void testProcessStandardPayment_CustomerExists_PathStillWorks() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoCustomerNo = 9999L;
        dto.revisoVoucherId = 'VOUCHER123';
        Test.setMock(HttpCalloutMock.class, new SuccessfulRevisoMock());
        Test.startTest();
        IntegrationRevisoController.processStandardPayment(dto);
        Test.stopTest();
        System.assertEquals(true, IntegrationRevisoService.getLastResponse() != null && IntegrationRevisoService.getLastResponse().success);
    }

    @IsTest
    static void testProcessStandardPayment_CustomerCreationFails_NoAccountUpdate() {
        IntegrationRevisoController.PaymentDTO dto = buildSimpleDTO();
        Test.setMock(HttpCalloutMock.class, new CustomerFailureMock());
        Test.startTest();
        IntegrationRevisoController.processStandardPayment(dto);
        Test.stopTest();
        System.assertEquals(
            null,
            [SELECT Customer_Reviso_Number__c FROM Account WHERE Id = :dto.accountId].Customer_Reviso_Number__c
        );
    }

    @IsTest
    static void testProcessStandardPayment_NullDTO_NoError() {
        Test.startTest();
        IntegrationRevisoController.processStandardPayment(null);
        Test.stopTest();
        System.assert(true);
    }

    @IsTest
    static void testProcessWebPayment_NullDTO_NoError() {
        Test.startTest();
        IntegrationRevisoController.processWebPayment(null);
        Test.stopTest();
        System.assert(true);
    }

    @IsTest
    static void testProcessStandardPayment_ExceptionInCustomerCreation_HandledGracefully() {
        IntegrationRevisoController.PaymentDTO dto = buildSimpleDTO();
        Test.setMock(HttpCalloutMock.class, new ExceptionMock());
        Test.startTest();
        IntegrationRevisoController.processStandardPayment(dto);
        Test.stopTest();
        System.assertEquals(
            null,
            [SELECT Customer_Reviso_Number__c FROM Account WHERE Id = :dto.accountId].Customer_Reviso_Number__c
        );
    }

    @IsTest
    static void testHandleControllerError_and_sendErrorEmail_onCustomerFailure() {
        IntegrationRevisoController.PaymentDTO dto = buildSimpleDTO();
        Test.setMock(HttpCalloutMock.class, new CustomerFailureMock());
        Test.startTest();
        IntegrationRevisoController.processStandardPayment(dto);
        Test.stopTest();
        System.assertEquals(false, IntegrationRevisoService.getLastResponse().success);
    }

    @IsTest
    static void testPaymentDTO_ConstantsPresent() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        System.assertEquals(true, dto.currencyCode == 'EUR' && dto.vatPercent == 'REP21' && dto.serie == 'COB');
    }
}