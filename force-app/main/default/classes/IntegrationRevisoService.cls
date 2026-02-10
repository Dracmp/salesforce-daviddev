public with sharing class IntegrationRevisoService {
    
    private static final String NAMED_CREDENTIAL = 'RevisoAPI';
    private static final String CONTENT_TYPE_JSON = 'application/json';
    private static final Integer HTTP_OK_MIN = 200;
    private static final Integer HTTP_OK_MAX = 299;
    
    private static IntegrationResponse lastResponse;
    
    public static IntegrationResponse getLastResponse() {
        return lastResponse;
    }
    
    public static void upsertCustomer(IntegrationRevisoController.PaymentDTO dto) {
        if (dto == null) {
            lastResponse = new IntegrationResponse(false, 'Invalid DTO', 'NULL_DTO');
            IntegrationRevisoLogger.logError('Cannot upsert customer: DTO is null');
            return;
        }
        
        if (dto.revisoCustomerNo != null) {
            lastResponse = new IntegrationResponse(true, 'Customer already exists', null);
            IntegrationRevisoLogger.logInfo('Customer already exists with ID: ' + dto.revisoCustomerNo);
            return;
        }
        
        try {
            String body = RevisoMapper.buildCustomerBody(dto);
            HttpResponse res = sendRequest('POST', '/customers', body);
            lastResponse = RevisoMapper.parseCustomer(res, dto);
            logResponse('upsertCustomer', res, body, dto);
        } catch(Exception e) {
            handleError('upsertCustomer', e, dto);
        }
    }
    
    
    public static void upsertWebCustomer(IntegrationRevisoController.PaymentDTO dto) {
        if (dto == null) {
            lastResponse = new IntegrationResponse(false, 'Invalid DTO', 'NULL_DTO');
            IntegrationRevisoLogger.logError('Cannot upsert Web customer: DTO is null');
            return;
        }
        if (dto.revisoCustomerNo != null) {
            lastResponse = new IntegrationResponse(true, 'Web customer exists', null);
            IntegrationRevisoLogger.logInfo('Web customer already exists: ' + dto.revisoCustomerNo);
            return;
        }
        try {
            String body = RevisoMapper.buildWebCustomerBody(dto);
            HttpResponse res = sendRequest('POST', '/customers', body);
            lastResponse = RevisoMapper.parseCustomer(res, dto);
            logResponse('upsertWebCustomer', res, body, dto);
        } catch(Exception e) {
            handleError('upsertWebCustomer', e, dto);
        }
    }
    
    
    public static void createInvoice(IntegrationRevisoController.PaymentDTO dto) {
        if (dto == null) {
            lastResponse = new IntegrationResponse(false, 'Invalid DTO', 'NULL_DTO');
            IntegrationRevisoLogger.logError('Cannot create invoice: DTO is null');
            return;
        }
        
        try {
            
            String draftBody = RevisoMapper.buildInvoiceBody(dto);
            HttpResponse draftRes = sendRequest('POST', '/v2/invoices/drafts', draftBody);
            
            IntegrationResponse draftResponse = RevisoMapper.parseInvoiceDraft(draftRes, dto);
            logResponse('createInvoice-draft', draftRes, draftBody, dto);
            if (!draftResponse.success) {
                lastResponse = draftResponse;
                return;
            }
            
            String bookBody =  RevisoMapper.bookDraftInvoice(dto.revisoVoucherId);
            
            HttpResponse bookRes = sendRequest('POST', '/v2/invoices/booked',bookBody );
            lastResponse = RevisoMapper.parseInvoiceBook(bookRes, dto);
            logResponse('createInvoice-book', bookRes, bookBody, dto);
            
        } catch(Exception e) {
            handleError('createInvoice', e, dto);
        }
    }
    
    
    public static void matchPayment(IntegrationRevisoController.PaymentDTO dto) {
        if (dto == null) {
            lastResponse = new IntegrationResponse(false, 'Invalid DTO', 'NULL_DTO');
            IntegrationRevisoLogger.logError('Cannot match payment: DTO is null');
            return;
        }
        
        if (dto.revisoVoucherId == null) {
            lastResponse = new IntegrationResponse(false, 'Missing voucher ID', 'NO_VOUCHER');
            IntegrationRevisoLogger.logError('Cannot match payment: Missing voucher ID for payment ' + dto.paymentId);
            return;
        }
        
        try {
            
            String matchBody = RevisoMapper.buildMatchBody(dto);
            HttpResponse matchRes = sendRequest('POST', '/vouchers/drafts/customer-payments', matchBody);
            lastResponse = RevisoMapper.parsePaymentDraft(matchRes, dto);
            logResponse('createVoucherDraft', matchRes, matchBody, dto);
            
            if (lastResponse.success) {
                String bookingBody = RevisoMapper.bookDraftPayment(dto, dto.revisoVoucherId);
                HttpResponse bookRes  = sendRequest('POST', '/vouchers/booked', bookingBody);
                lastResponse = RevisoMapper.parseMatch(bookRes , dto);
                logResponse('createPayment', bookRes, bookingBody, dto);
            }
        } catch(Exception e) {
            handleError('matchPayment', e, dto);
        }
    }
    
    private static HttpResponse sendRequest(String method, String path, String body) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:' + NAMED_CREDENTIAL + path);
        req.setMethod(method);
        req.setHeader('Content-Type', CONTENT_TYPE_JSON);
        req.setTimeout(50000);
        
        if (String.isNotBlank(body)) {
            req.setBody(body);
        }
        
        Http http = new Http();
        HttpResponse res = http.send(req);
        
        System.debug('🌐 [' + method + ' ' + path + '] Status='
            +              + res.getStatusCode()
            +                + ' Body='
            +                + res.getBody());
        
        if (res.getStatusCode() < HTTP_OK_MIN || res.getStatusCode() > HTTP_OK_MAX) {
            IntegrationRevisoLogger.logError(String.format(
                'HTTP Error in {0}: Status {1} - {2}',
            new List<String>{
                method + ' ' + path,
                String.valueOf(res.getStatusCode()),
                res.getStatus()
            }
            ));
        }
        
        return res;
    }
    
    private static void logResponse(  String operation, HttpResponse res,  String requestBody, IntegrationRevisoController.PaymentDTO dto) {
        Boolean isSuccess = res.getStatusCode() >= HTTP_OK_MIN
            && res.getStatusCode() <  HTTP_OK_MAX;
        IntegrationResponse apiResponse = new IntegrationResponse(
            isSuccess,
        isSuccess ? 'Operación OK' : 'Error en operación',
        isSuccess ? null : 'HTTP_' + res.getStatusCode()
            );
        
        String responseBody = res.getBody();
        Map<String, Object> responseData = new Map<String, Object>();
        
        try {
            if (String.isNotBlank(responseBody)) {
                responseData = (Map<String, Object>)JSON.deserializeUntyped(responseBody);
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.WARN, 'No se pudo parsear la respuesta como JSON: ' + e.getMessage());
        }
        
        Map<String,Object> ctx = new Map<String,Object>{
            'operation'     => operation,
            'statusCode'    => res.getStatusCode(),
            'statusMessage' => res.getStatus(),
            'responseBody'  => res.getBody(),
            'requestBody'   => requestBody,
            'paymentId'     => dto.paymentId,
            'pedidoId'      => dto.pedidoId,
            'accountId'     => dto.accountId
        };
        
        String detailedMessage = String.format('API {0} - Status: {1} ({2}) - Content-Type: {3}',
        new List<String>{
            operation,
            String.valueOf(res.getStatusCode()),
            res.getStatus(),
            res.getHeader('Content-Type')
        });
        
        IntegrationRevisoLogger.logIntegrationStep(operation, apiResponse, ctx);
        
        System.debug(isSuccess ? LoggingLevel.INFO : LoggingLevel.ERROR,
        detailedMessage + '\nBody: ' + responseBody.left(500) + (responseBody.length() > 500 ? '...' : ''));
    }
    
    private static void handleError(String operation, Exception e, IntegrationRevisoController.PaymentDTO dto) {
        String errorMessage = String.format('ERROR en {0}: {1} | Tipo: {2} | Línea: {3}',
        new List<String>{
            operation,
            e.getMessage(),
            e.getTypeName(),
            String.valueOf(e.getLineNumber())
        });
        
        Map<String, Object> contextData = new Map<String, Object>();
        if (dto != null) {
            contextData.put('paymentId', dto.paymentId);
            contextData.put('pedidoId', dto.pedidoId);
            contextData.put('accountId', dto.accountId);
        }
        contextData.put('operationType', operation);
        contextData.put('exceptionType', e.getTypeName());
        contextData.put('lineNumber', e.getLineNumber());
        contextData.put('stackTrace', e.getStackTraceString());
        
        IntegrationRevisoLogger.logIntegrationStep(operation,
        new IntegrationResponse(false, e.getMessage(), 'INTERNAL_ERROR'),
        contextData);
        
        lastResponse = new IntegrationResponse(false, e.getMessage(), 'INTERNAL_ERROR');
    }
}