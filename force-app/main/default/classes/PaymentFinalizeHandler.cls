public without sharing class PaymentFinalizeHandler {
    public static void handle(List<Payment_Finalize_Stripe_Reviso__e> evts){
        Map<Id, Payment_Finalize_Stripe_Reviso__e> byPay = new Map<Id, Payment_Finalize_Stripe_Reviso__e>();
        for (Payment_Finalize_Stripe_Reviso__e e : evts){
            if (e.PaymentId__c != null) byPay.put((Id)e.PaymentId__c, e);
        }
        if (byPay.isEmpty()) return;

        List<Payment__c> payUpd = new List<Payment__c>();
        for (Id pid : byPay.keySet()){
            Payment_Finalize_Stripe_Reviso__e e = byPay.get(pid);
            payUpd.add(new Payment__c(
                Id                       = pid,
                Reviso_Status__c         = 'Pago procesado en Reviso',
                Reviso_Invoice_Number__c = String.isBlank(e.DisplayInvoiceNumber__c) ? null : e.DisplayInvoiceNumber__c
            ));
        }
        if (!payUpd.isEmpty()) update payUpd;

        List<RevisoPedido__c> pedUpd = new List<RevisoPedido__c>();
        for (Payment_Finalize_Stripe_Reviso__e e : evts){
            if (e.PedidoId__c != null && !String.isBlank(e.DisplayInvoiceNumber__c)){
                pedUpd.add(new RevisoPedido__c(
                    Id                = (Id)e.PedidoId__c,
                    productNumber__c  = e.DisplayInvoiceNumber__c
                ));
            }
        }
        if (!pedUpd.isEmpty()) update pedUpd;
    }
}