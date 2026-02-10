public with sharing class PaymentToRevisoFlow implements Queueable, Database.AllowsCallouts {
    
    public enum FlowAction { CHARGE, REFUND }
    
    private final List<Id> paymentIds;
    private final FlowAction action;
    private static final String STATUS_CHARGED  = '03';
    private static final String STATUS_REFUNDED = 'Devuelto';
    
    public PaymentToRevisoFlow(List<Id> ids) {
        this(ids, FlowAction.CHARGE);
    }
    
    public PaymentToRevisoFlow(List<Id> ids, FlowAction action) {
        paymentIds = ids;
        this.action = action == null ? FlowAction.CHARGE : action;
    }
    
    public void execute(QueueableContext qc) {
        try {
            processPayments();
        } catch(Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in PaymentToRevisoFlow: ' + e.getMessage());
            throw new PaymentProcessingException('Failed to process payments: ' + e.getMessage());
        }
    }
    
    private void processPayments() {
        if (paymentIds == null || paymentIds.isEmpty()) {
            return;
        }
        
        PaymentSelector selector = new PaymentSelector();
        String statusFilter = action == FlowAction.REFUND ? STATUS_REFUNDED : STATUS_CHARGED;
        List<Payment__c> payments =
            selector.selectForRevisoProcessing(new Set<Id>(paymentIds), statusFilter);
        
        if(payments.isEmpty()) {
            return;
        }
        
        for(Payment__c payment : payments) {
            try {
                processSinglePayment(payment);
                
            } catch(Exception e) {
                System.debug(LoggingLevel.ERROR,
                'Failed to process payment ' + payment.Id + ': ' + e.getMessage());
            }
        }
    }
    
    private void processSinglePayment(Payment__c payment) {
        IntegrationRevisoController.PaymentDTO dto = new IntegrationRevisoController.PaymentDTO(payment);
        dto.isRefund = (action == FlowAction.REFUND);
        
        if (isWebPayment(payment)) {
            IntegrationRevisoController.processWebPayment(dto, false);
        } else {
            IntegrationRevisoController.processStandardPayment(dto, false);
        }
    }
    
    private Boolean isWebPayment(Payment__c payment) {
        if (payment == null) return false;
        
        if (!String.isBlank(payment.Origin__c) && payment.Origin__c.equalsIgnoreCase('Stripe')) {
            return true;
        }
        
        String claseServicio = payment.Pedido__r != null ? payment.Pedido__r.Clase_Servicio__c : null;
        return !String.isBlank(claseServicio) && claseServicio.equalsIgnoreCase('Premium');
    }
    
    public class PaymentProcessingException extends Exception {}
}