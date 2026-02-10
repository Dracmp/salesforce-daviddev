@IsTest
private class RevisoMapperTest {
    
    private static IntegrationRevisoController.PaymentDTO createTestDTO() {
        Payment__c pay = new Payment__c(
            PaymentAmount__c = 121,
        PaymentDate__c   = Date.today(),
        PaymentMethod__c = '01'
            );
        
        IntegrationRevisoController.PaymentDTO dto =
            new IntegrationRevisoController.PaymentDTO(pay);
        
        dto.customerName     = 'Cliente Prueba';
        dto.customerAddress  = 'C/ Falsa 123';
        dto.customerCity     = 'Barcelona';
        dto.customerCountry  = 'España';
        dto.customerPostal   = '08001';
        dto.customerEmail    = 'cliente@prueba.com';
        dto.customerPhone    = '600123456';
        dto.customerDni      = 'X1234567A';
        dto.revisoCustomerNo = 555L;
        dto.invoiceDate      = Date.newInstance(2025, 6, 15);
        dto.amountPreIVA     = 100;
        dto.claseServicio    = 'ip';
        dto.amount           = 121;
        return dto;
    }

    @IsTest static void testBuildPaymentLinesRefundSkipsStripeFee() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        dto.isRefund = true;
        dto.stripeFee = 15;
        dto.amount = 121;
        dto.revisoPaymentDocId = 10;
        dto.revisoCustomerNo = 1;

        String json = RevisoMapper.buildMatchBody(dto);
        Map<String,Object> m = (Map<String,Object>) System.JSON.deserializeUntyped(json);
        List<Object> lines = (List<Object>) m.get('lines');
        System.assertEquals(2, lines.size(), 'Refund no debe incluir comisiones Stripe normales');
    }

    @IsTest static void testBuildPaymentLinesDisputeAddsFee() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        dto.isRefund = true;
        dto.stripeDisputeFee = 20;
        dto.amount = 121;
        dto.revisoPaymentDocId = 10;
        dto.revisoCustomerNo = 1;

        String json = RevisoMapper.buildMatchBody(dto);
        Map<String,Object> m = (Map<String,Object>) System.JSON.deserializeUntyped(json);
        List<Object> lines = (List<Object>) m.get('lines');

        System.assertEquals(4, lines.size(), 'Refund con disputa debe incluir líneas de fee de disputa');
        Boolean hasDispute = false;
        for (Object o : lines) {
            Map<String,Object> line = (Map<String,Object>) o;
            if (line.containsKey('contraAccount')) {
                Map<String,Object> ca = (Map<String,Object>) line.get('contraAccount');
                if (ca != null && '626000001' == (String) ca.get('accountNumber')) {
                    hasDispute = true;
                }
            }
        }
        System.assertEquals(true, hasDispute, 'Debe existir línea con cuenta de disputa');
    }
    
    
    @IsTest static void testBuildCustomerBody() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        String json = RevisoMapper.buildCustomerBody(dto);
        
        Map<String,Object> m = (Map<String,Object>) System.JSON.deserializeUntyped(json);
        
        System.assertEquals(dto.customerName, m.get('name'));
        System.assertEquals(dto.customerAddress, m.get('address'));
        System.assertEquals(dto.customerCity,    m.get('city'));
        System.assertEquals(dto.customerCountry, m.get('country'));
        System.assertEquals(dto.customerPostal,  m.get('postalCode'));
        System.assertEquals(dto.customerEmail,   m.get('email'));
        System.assertEquals(dto.customerPhone,   m.get('telephoneAndFaxNumber'));
        System.assertEquals(dto.customerDni,     m.get('corporateIdentificationNumber'));
    }
    
    @IsTest static void testBuildWebCustomerBody() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        String json = RevisoMapper.buildWebCustomerBody(dto);
        
        Map<String,Object> m = (Map<String,Object>) System.JSON.deserializeUntyped(json);
        
        System.assertEquals(dto.customerName, m.get('name'));
        System.assertEquals(dto.currencyCode, m.get('currency'));
        System.assertEquals(dto.customerEmail, m.get('email'));
        System.assertEquals(dto.customerPhone, m.get('telephoneAndFaxNumber'));
        
        Map<String, Object> grp = (Map<String, Object>) m.get('customerGroup');
        System.assertEquals(1, grp.get('customerGroupNumber'));
        
        Map<String, Object> vat = (Map<String, Object>) m.get('vatZone');
        System.assertEquals(1, vat.get('vatZoneNumber'));
        
        Map<String, Object> pt = (Map<String, Object>) m.get('paymentTerms');
        System.assertEquals(5, pt.get('paymentTermsNumber'));
    }
    
    
    @IsTest static void testBuildInvoiceBody() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        dto.amount = 121;
        String json = RevisoMapper.buildInvoiceBody(dto);
        
        Map<String,Object> m = (Map<String,Object>) System.JSON.deserializeUntyped(json);
        List<Object> lines = (List<Object>) m.get('lines');
        Map<String, Object> line = (Map<String, Object>) lines[0];
        
        System.assertEquals(100, (Decimal) line.get('unitNetPrice'));
    }
    
    
    @IsTest static void testParseCustomerSuccess() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        
        HttpResponse res = new HttpResponse();
        res.setStatusCode(200);
        res.setBody('{"customerNumber":123}');
        
        IntegrationResponse resp = RevisoMapper.parseCustomer(res, dto);
        System.assert(resp.success, 'Debe marcar éxito');
        System.assertEquals(123L, dto.revisoCustomerNo);
    }
    
    @IsTest static void testParseCustomerFailure() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        
        HttpResponse res = new HttpResponse();
        res.setStatusCode(400);
        res.setBody('{"error":"bad"}');
        
        IntegrationResponse resp = RevisoMapper.parseCustomer(res, dto);
        System.assert(!resp.success, 'Debe marcar fallo');
        System.assertEquals('HTTP_400', resp.errorCode);
    }
    @IsTest static void testBookDraftInvoice() {
        String body = RevisoMapper.bookDraftInvoice('D1');
        Map<String,Object> m = (Map<String,Object>) System.JSON.deserializeUntyped(body);
        System.assertEquals('D1', m.get('id'));
    }
    
    @IsTest static void testParseInvoiceDraftAndBook() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        
        HttpResponse draft = new HttpResponse();
        draft.setStatusCode(201);
        draft.setBody('{"id":"X1"}');
        IntegrationResponse r1 = RevisoMapper.parseInvoiceDraft(draft, dto);
        System.assert(r1.success, 'Draft OK');
        
        HttpResponse booked = new HttpResponse();
        booked.setStatusCode(200);
        booked.setBody('{"bookedInvoiceNumber":2,"displayInvoiceNumber":"INV-2"}');
        IntegrationResponse r2 = RevisoMapper.parseInvoiceBook(booked, dto);
        System.assert(r2.success, 'Book OK');
    }
    
    @IsTest static void testParseMatch() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        
        HttpResponse ok = new HttpResponse();
        ok.setStatusCode(200);
        ok.setBody('[]');
        IntegrationResponse r1 = RevisoMapper.parseMatch(ok, dto);
        System.assert(r1.success, 'Match OK');
        
        HttpResponse ko = new HttpResponse();
        ko.setStatusCode(500);
        ko.setBody('{"error":"fail"}');
        IntegrationResponse r2 = RevisoMapper.parseMatch(ko, dto);
        System.assert(!r2.success, 'Match KO');
    }
    
    @IsTest
    static void testBuildMatchBody() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        // Campos necesarios para el body del match
        dto.amountIVA            = 21;           // IVA para calcular el importe negativo
        dto.revisoPaymentDocId   = 2L;           // referencia de factura
        dto.displayInvoiceNumber = 'INV2';       // texto descriptivo
        dto.customerCity         = 'Barcelona';  // cuenta bancaria 572000000 según mapper
        
        String body = RevisoMapper.buildMatchBody(dto);
        Map<String, Object> m = (Map<String, Object>) System.JSON.deserializeUntyped(body);
        
        System.assertEquals('2025-06-15', (String) m.get('date'));
        System.assertEquals(dto.currencyCode, m.get('currency'));
        System.assertEquals(1.0, (Decimal) m.get('exchangeRate'));
        
        List<Object> lines = (List<Object>) m.get('lines');
        System.assertEquals(2, lines.size());
        
        // Línea 0: contraAccount (banco)
        Map<String, Object> l0 = (Map<String, Object>) lines[0];
        Map<String, Object> contra = (Map<String, Object>) l0.get('contraAccount');
        System.assertEquals('572000000', (String) contra.get('accountNumber'));
        System.assertEquals(((Decimal) -dto.amount).setScale(2), (Decimal) l0.get('amount'));
        System.assertEquals('Cobro factura ' + dto.displayInvoiceNumber, (String) l0.get('text'));
        
        // Línea 1: customer + invoiceReference
        Map<String, Object> l1 = (Map<String, Object>) lines[1];
        Map<String, Object> cust = (Map<String, Object>) l1.get('customer');
        System.assertEquals(dto.revisoCustomerNo, cust.get('customerNumber'));
        System.assertEquals(String.valueOf(dto.revisoPaymentDocId), (String) l1.get('invoiceReference'));
        System.assertEquals(((Decimal) -dto.amount).setScale(2), (Decimal) l1.get('amount'));
        System.assertEquals('Aplicación cliente ' + dto.displayInvoiceNumber, (String) l1.get('text'));
    }
    
    
    @IsTest
    static void testMapClaseServicioToProductNameCoverage() {
        Map<String, String> expectations = new Map<String, String>{
            'ip'                       => 'HONORARIOS INICIALES IP',
            'despido'                  => 'LABORAL',
            'discapacidad'             => 'RESTO SERVICIOS',
            'cp'                       => 'RESTO SERVICIOS',
            'estudio'                  => 'Producto Desconocido',
            'cálculo'                  => 'Producto Desconocido',
            'presentación'             => 'Producto Desconocido',
            'upgrade cálculo e'        => 'Producto Desconocido',
            'upgrade presetación c'    => 'Producto Desconocido',
            'upgrade presetación e'    => 'Producto Desconocido',
            'compatibilidad'           => 'RESTO SERVICIOS',
            'revisión'                 => 'HONORARIOS INICIALES IP',
            'premium'                  => 'RESTO SERVICIOS',
            'it'                       => 'RESTO DE SERVICIOS',
            'seguro de vida'           => 'RESTO DE SERVICIOS',
            'reclamación laboral'      => 'LABORAL',
            'otros'                    => 'RESTO DE SERVICIOS',
            'complemento paternidad'   => 'RESTO DE SERVICIOS',
            null                       => 'Producto Desconocido'
        };

        for (String claseServicio : expectations.keySet()) {
            IntegrationRevisoController.PaymentDTO dto = createTestDTO();
            dto.claseServicio = claseServicio;

            String json = RevisoMapper.buildInvoiceBody(dto);
            Map<String,Object> parsed = (Map<String,Object>) System.JSON.deserializeUntyped(json);
            List<Object> lines = (List<Object>) parsed.get('lines');
            Map<String,Object> line0 = (Map<String,Object>) lines[0];

            System.assertEquals(expectations.get(claseServicio), (String) line0.get('description'),
                'Descripción incorrecta para clase: ' + String.valueOf(claseServicio));
        }
    }
    
    
    @IsTest
    static void testParsePaymentDraft_SuccessAndFailure() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        
        HttpResponse ok = new HttpResponse();
        ok.setStatusCode(200);
        ok.setBody('{"voucherId":"V1"}');
        IntegrationResponse r1 = RevisoMapper.parsePaymentDraft(ok, dto);
        System.assert(r1.success, 'Debe ser OK');
        System.assertEquals('V1', dto.revisoVoucherId);
        
        HttpResponse ko = new HttpResponse();
        ko.setStatusCode(400);
        ko.setBody('{"error":"bad"}');
        IntegrationResponse r2 = RevisoMapper.parsePaymentDraft(ko, dto);
        System.assert(!r2.success, 'Debe fallar con HTTP 400');
        System.assertEquals('HTTP_400', r2.errorCode);
    }
    
    @IsTest
    static void testBookDraftPayment() {
        IntegrationRevisoController.PaymentDTO dto = createTestDTO();
        String body = RevisoMapper.bookDraftPayment(dto, 'V1');
        
        List<Object> arr = (List<Object>) System.JSON.deserializeUntyped(body);
        System.assertEquals(1, arr.size());
        Map<String, Object> item = (Map<String, Object>) arr[0];
        System.assertEquals('V1', (String) item.get('voucherId'));
        System.assertEquals('2025-06-15', (String) item.get('date'));
    }
    
    
}