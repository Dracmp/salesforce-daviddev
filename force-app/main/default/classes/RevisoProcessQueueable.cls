public class RevisoProcessQueueable implements Queueable, Database.AllowsCallouts {
    private static final String PAYMENT_REVISIO_STATUS_PROCESSED = 'Pago procesado en Reviso';
    
    private IntegrationRevisoController.PaymentDTO dto;
    private Boolean isWeb;
    
    public RevisoProcessQueueable(IntegrationRevisoController.PaymentDTO dto) {
        this.dto = dto;
        this.isWeb = false;
    }
    
    public RevisoProcessQueueable(IntegrationRevisoController.PaymentDTO dto, Boolean isWeb) {
        this.dto = dto;
        this.isWeb = isWeb;
    }
    
    public void execute(QueueableContext context) {
        process(dto, isWeb);
    }
    
    public static void processInline(IntegrationRevisoController.PaymentDTO dto, Boolean isWeb) {
        process(dto, isWeb);
    }
    
    private static void process(IntegrationRevisoController.PaymentDTO dto, Boolean isWeb) {
        if (dto == null) return;
        
        try {
            IntegrationRevisoService.createInvoice(dto);
            ensureLastResponseOk('createInvoice');
            
            IntegrationRevisoService.matchPayment(dto);
            ensureLastResponseOk('matchPayment');
            
            if (!isWeb) {
                finalizeSalesforceRecords(dto);
            }
            else {
                Payment_Finalize_Stripe_Reviso__e evt = new Payment_Finalize_Stripe_Reviso__e(
                    PaymentId__c            = (Id) dto.paymentId,
                PedidoId__c             = (Id) dto.pedidoId,
                DisplayInvoiceNumber__c = dto.displayInvoiceNumber
                    );
                Database.SaveResult sr = EventBus.publish(evt);
                System.debug('Payment_Finalize_Stripe_Reviso__e publish: ' + sr.isSuccess());
            }
            
        } catch(Exception e) {
            handleProcessError('RevisoProcessQueueable', e, dto, isWeb);
        }
    }
    
    private static void finalizeSalesforceRecords(IntegrationRevisoController.PaymentDTO dto) {
        if (dto == null) return;
        
        List<RevisoPedido__c> pedidosToUpdate = new List<RevisoPedido__c>();
        
        if (dto.revisoPaymentDocId != null && dto.pedidoId != null && dto.displayInvoiceNumber != null) {
            pedidosToUpdate.add(new RevisoPedido__c(
                Id = dto.pedidoId,
            external_id__c = String.valueOf(dto.revisoPaymentDocId),
            productNumber__c = dto.displayInvoiceNumber
                ));
        }
        
        if (!pedidosToUpdate.isEmpty()) {
            Database.update(pedidosToUpdate, false);
        }
        
        if (dto.paymentId != null) {
            Payment__c paymentUpdate = new Payment__c(
                Id = dto.paymentId,
            Reviso_Status__c = PAYMENT_REVISIO_STATUS_PROCESSED
                );
            if (String.isNotBlank(dto.displayInvoiceNumber)) {
                paymentUpdate.Reviso_Invoice_Number__c = dto.displayInvoiceNumber;
            }
            Database.update(paymentUpdate, false);
        }
        
        if (dto.paymentId != null) {
            try {
                String pdfId = InvoicePDFController.savePdfFile(dto.paymentId, dto.displayInvoiceNumber);
                InvoicePDFController.sendEmailWithAttachment(dto, pdfId);
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, 'Error generating/sending PDF: ' + e.getMessage());
            }
        }
    }
    
    private static void handleProcessError(String operation, Exception e, IntegrationRevisoController.PaymentDTO dto, Boolean isWeb) {
        System.debug(LoggingLevel.ERROR, 'Error in ' + operation + ': ' + e.getMessage());
        
        Map<String, Object> contextData = new Map<String, Object>();
        if (dto != null) {
            contextData.put('paymentId', dto.paymentId);
            contextData.put('pedidoId', dto.pedidoId);
            contextData.put('accountId', dto.accountId);
        }
        contextData.put('isWeb', isWeb);
        contextData.put('exceptionType', e.getTypeName());
        contextData.put('errorMessage', e.getMessage());
        contextData.put('stackTrace', e.getStackTraceString());
        contextData.put('lineNumber', e.getLineNumber());
        
        IntegrationRevisoLogger.logIntegrationStep(
            operation,
        new IntegrationResponse(false, 'Queueable error', 'QUEUEABLE_ERROR'),
        contextData
            );
    }
    
    private static IntegrationResponse ensureLastResponseOk(String operation) {
        IntegrationResponse response = IntegrationRevisoService.getLastResponse();
        if (response == null || !response.isOk()) {
            String errorCode = response != null ? response.errorCode : 'NO_RESPONSE';
            String message = response != null ? response.message : 'No response from IntegrationRevisoService';
            throw new IntegrationRevisoController.RevisoIntegrationException(
                operation + ' failed: ' + errorCode + ' - ' + message
                );
        }
        return response;
    }
    
}