public with sharing class PedidoPaymentsController {

    @AuraEnabled
    public static Map<String,Object> savePayments(List<Payment__c> payments) {

        List<PaymentService.PaymentDTO> dtos = new List<PaymentService.PaymentDTO>();
        for(Payment__c p : payments){
            PaymentService.PaymentDTO dto = new PaymentService.PaymentDTO();
            dto.pedidoId   = p.Pedido__c;
            dto.accountId  = p.Account__c;
            dto.amount     = p.PaymentAmount__c;
            dto.paymentDate= p.PaymentDate__c;
            dto.status     = p.Status__c;
            dto.paymentMethod = p.PaymentMethod__c;
            dto.serviceId  = p.Service__c;
            dtos.add(dto);
        }

        PaymentService.PaymentServiceInterface srv =
            new PaymentService.PaymentServiceImpl();

        return srv.createAndCommit(dtos); 
    }
}