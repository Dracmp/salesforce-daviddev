@IsTest
private class IntegrationRevisoServiceTest {
    private class CustomerMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type','application/json');
            res.setBody('{"customerNumber":123}');
            res.setStatusCode(201);
            return res;
        }
    }
    
    private class ExceptionMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Simulated failure');
        }
    }
    
    private class InvoiceMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type','application/json');
            String url = req.getEndpoint();
            if ( url.contains('/v2/invoices/drafts') ) {
                res.setBody('{"id":"DRAFT123"}');
                res.setStatusCode(201);
            } else {
                res.setBody('{"bookedInvoiceNumber":555,"displayInvoiceNumber":"INV555"}');
                res.setStatusCode(200);
            }
            return res;
        }
    }
    
    private class MatchFlowMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type','application/json');
            String url = req.getEndpoint();
            if ( url.contains('/vouchers/drafts/customer-payments') ) {
                res.setBody('{"voucherId":"VOUCHER123"}');
                res.setStatusCode(200);
            } else {
                res.setBody('[]');
                res.setStatusCode(200);
            }
            return res;
        }
    }
    
    private static IntegrationRevisoController.PaymentDTO buildDTO() {
        Payment__c dummy = new Payment__c();
        IntegrationRevisoController.PaymentDTO dto =
            new IntegrationRevisoController.PaymentDTO(dummy);
        
        dto.customerName    = 'Cliente Test';
        dto.customerAddress = 'Calle Falsa 1';
        dto.customerCity    = 'Barcelona';
        dto.customerCountry = 'España';
        dto.customerPostal  = '08001';
        dto.customerEmail   = 'test@correo.com';
        dto.customerPhone   = '600123456';
        dto.customerDni     = 'X1234567A';
        
        dto.invoiceDate     = Date.newInstance(2025,7,1);
        dto.amountPreIVA  = 100.00;
        dto.amount        = 121.00;
        dto.claseServicio   = 'ip';
        dto.amountIVA     = 21.00;
        dto.paymentMethod = '01';
        
        return dto;
    }
    
    
    @IsTest static void testUpsertCustomer_New() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoCustomerNo = null;
        
        Test.setMock(HttpCalloutMock.class, new CustomerMock());
        Test.startTest();
        IntegrationRevisoService.upsertCustomer(dto);
        Test.stopTest();
        
        IntegrationResponse resp = IntegrationRevisoService.getLastResponse();
        System.assert(resp.success, 'Debe ser éxito al crear nuevo cliente');
        System.assertEquals('Cliente 123', resp.message);
        System.assertEquals(123L, dto.revisoCustomerNo);
    }
    
    @IsTest static void testUpsertCustomer_Existing() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoCustomerNo = 999L;
        
        Test.startTest();
        IntegrationRevisoService.upsertCustomer(dto);
        Test.stopTest();
        
        IntegrationResponse resp = IntegrationRevisoService.getLastResponse();
        System.assert(resp.success, 'Debe ser éxito si cliente ya existía');
        System.assert(
            resp.message.contains('already exists') ||
            resp.message.contains('exists'),
        'Mensaje debe indicar que ya existía'
            );
    }
    
    @IsTest static void testCreateInvoice_FullFlow() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoCustomerNo = 123L;
        
        Test.setMock(HttpCalloutMock.class, new InvoiceMock());
        Test.startTest();
        IntegrationRevisoService.createInvoice(dto);
        Test.stopTest();
        
        IntegrationResponse resp = IntegrationRevisoService.getLastResponse();
        System.assert(resp.success, 'Booking de factura debe ser éxito');
        System.assertEquals('Factura publicada 555', resp.message);
        System.assertEquals('DRAFT123', dto.revisoVoucherId);
        System.assertEquals(555L, dto.revisoPaymentDocId);
        System.assertEquals('INV555', dto.displayInvoiceNumber);
    }
    
    @IsTest static void testMatchPayment_NoVoucher() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoVoucherId = null;
        
        Test.startTest();
        IntegrationRevisoService.matchPayment(dto);
        Test.stopTest();
        
        IntegrationResponse resp = IntegrationRevisoService.getLastResponse();
        System.assert(!resp.success, 'Debe fallar sin voucherId');
        System.assertEquals('Missing voucher ID', resp.message);
        System.assertEquals('NO_VOUCHER', resp.errorCode);
    }
    
    @IsTest static void testMatchPayment_FullFlow() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoVoucherId = 'INIT';
        
        Test.setMock(HttpCalloutMock.class, new MatchFlowMock());
        Test.startTest();
        IntegrationRevisoService.matchPayment(dto);
        Test.stopTest();
        
        IntegrationResponse resp = IntegrationRevisoService.getLastResponse();
        System.assertEquals('Cobro aplicado correctamente', resp.message);
    }
    
    @IsTest
    static void testHandleError_onUpsertCustomer() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoCustomerNo = null;
        
        Test.setMock(HttpCalloutMock.class, new ExceptionMock());
        Test.startTest();
        IntegrationRevisoService.upsertCustomer(dto);
        Test.stopTest();
        
        IntegrationResponse resp = IntegrationRevisoService.getLastResponse();
        System.assertEquals(false, resp.success);
        System.assertEquals('INTERNAL_ERROR', resp.errorCode);
    }
    
    @IsTest
    static void testHandleError_onCreateInvoice() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoCustomerNo = 1;     
        Test.setMock(HttpCalloutMock.class, new ExceptionMock());
        Test.startTest();
        IntegrationRevisoService.createInvoice(dto);
        Test.stopTest();
        
        IntegrationResponse resp = IntegrationRevisoService.getLastResponse();
        System.assertEquals(false, resp.success);
        System.assertEquals('INTERNAL_ERROR', resp.errorCode);
    }
    
    @IsTest
    static void testHandleError_onMatchPayment() {
        IntegrationRevisoController.PaymentDTO dto = buildDTO();
        dto.revisoVoucherId = 'X'; 
        Test.setMock(HttpCalloutMock.class, new ExceptionMock());
        Test.startTest();
        IntegrationRevisoService.matchPayment(dto);
        Test.stopTest();
        
        IntegrationResponse resp = IntegrationRevisoService.getLastResponse();
        System.assertEquals(false, resp.success);
        System.assertEquals('INTERNAL_ERROR', resp.errorCode);
    }
    
}