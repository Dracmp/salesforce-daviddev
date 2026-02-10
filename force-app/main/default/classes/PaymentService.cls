public without sharing class PaymentService {

    public interface PaymentServiceInterface {
        Payment__c              newPayment(PaymentDTO dto);
        List<Payment__c>        newPayments(List<PaymentDTO> dtos);
        Map<String,Object>      createAndCommit(PaymentDTO dto);
        Map<String,Object>      createAndCommit(List<PaymentDTO> dtos);
    }
    public class PaymentDTO {
        public Id       pedidoId;
        public Id       accountId;
        public Decimal  amount;

        public Date     paymentDate;
        public String   status;        
        public String   paymentMethod;
        public Id       serviceId;
        public Map<String,Object> extras = new Map<String,Object>();
    }

    public without sharing class PaymentServiceImpl implements PaymentServiceInterface {

        public Payment__c newPayment(PaymentDTO dto){
            return build(dto);
        }
        public List<Payment__c> newPayments(List<PaymentDTO> dtos){
            List<Payment__c> out = new List<Payment__c>();
            for(PaymentDTO d : dtos) out.add(build(d));
            return out;
        }

        public Map<String,Object> createAndCommit(PaymentDTO dto){
            return createAndCommit(new List<PaymentDTO>{ dto });
        }
        public Map<String,Object> createAndCommit(List<PaymentDTO> dtos){
            Map<String,Object> res = new Map<String,Object>();
            Savepoint sp = Database.setSavepoint();
        
            fflib_SObjectUnitOfWork uow =
                new fflib_SObjectUnitOfWork(
                    new List<Schema.SObjectType>{ Payment__c.SObjectType }
                );
        
            List<Payment__c> payments = newPayments(dtos);
            for(Payment__c p : payments) uow.registerNew(p);
        
            try{
                uow.commitWork();
        
                List<Id> ids = new List<Id>();
                for(Payment__c p : payments) ids.add(p.Id);
        
                res.put('success',    true);
                res.put('paymentIds', ids);
        
            }catch(Exception e){
                Database.rollback(sp);
                res.put('success', false);
                res.put('error',   e.getMessage());
            }
            return res;
        }

        private Payment__c build(PaymentDTO dto){
            validate(dto);

            if(dto.paymentDate == null) dto.paymentDate = Date.today();
            if(String.isBlank(dto.status)) dto.status = '01';   // pendiente

            Payment__c p = new Payment__c(
                Pedido__c        = dto.pedidoId,
                Account__c       = dto.accountId,
                PaymentAmount__c = dto.amount,
                PaymentDate__c   = dto.paymentDate,
                Status__c        = dto.status,
                PaymentMethod__c = dto.paymentMethod,
                Service__c       = dto.serviceId
            );

            /* Copia dinámica de extras (si coinciden nombres de campo) */
            if(!dto.extras.isEmpty()){
                Map<String,Schema.SObjectField> fMap =
                    Payment__c.SObjectType.getDescribe().fields.getMap();
                for(String k : dto.extras.keySet())
                    if(fMap.containsKey(k)) p.put(k, dto.extras.get(k));
            }
            return p;
        }

        private void validate(PaymentDTO dto){
            if(dto == null)                throw new IllegalArgumentException('DTO nulo');
            if(dto.accountId == null)      throw new IllegalArgumentException('accountId req.');
            if(dto.amount == null)         throw new IllegalArgumentException('amount req.');
        }
    }


    public static void updateParentPedido(List<Payment__c> payments) {
        if (payments == null || payments.isEmpty()) {
            return;
        }

        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.sObjectType> {
                RevisoPedido__c.sObjectType
            }
        );

        for (Payment__c p : payments) {
            if (p != null && String.isNotEmpty(p.Pedido__c)) {
                uow.registerDirty(
                    new RevisoPedido__c(Id = p.Pedido__c)
                );
            }
        }

        uow.commitWork();
    }

    public static void setSummaryStatus(List<Payment__c> payments, Map<Id, Payment__c> priorValues) {
        if (payments == null || payments.isEmpty()) {
            return;
        }

        Map<Id, Payment__c> previous = priorValues == null
            ? new Map<Id, Payment__c>()
            : priorValues;

        Set<Id> servicesIds = new Set<Id>();
        Set<Id> completedPaymentIds = new Set<Id>();

        for (Payment__c p : payments) {
            if (p == null) {
                continue;
            }

            if (p.Status__c == '03' && p.Id != null && p.Status__c != previous.get(p.Id)?.Status__c) {
                completedPaymentIds.add(p.Id);
            }

            if (p.Service__c != null) {
                servicesIds.add(p.Service__c);
            }
        }

        if (servicesIds.isEmpty()) {
            return;
        }

        Map<Id, List<Payment__c>> paymentsByServiceId = new Map<Id, List<Payment__c>>();

        for (Payment__c p : [
            SELECT Id, Service__c, Status__c, ScheduledDate__c, PaymentAmount__c
            FROM Payment__c
            WHERE Service__c IN :servicesIds
              AND Status__c != '03'
              AND Id NOT IN :completedPaymentIds
        ]) {
            if (!paymentsByServiceId.containsKey(p.Service__c)) {
                paymentsByServiceId.put(p.Service__c, new List<Payment__c>());
            }
            paymentsByServiceId.get(p.Service__c).add(p);
        }

        for (Payment__c p : payments) {
            if (p == null || p.Service__c == null) {
                continue;
            }

            if (paymentsByServiceId.containsKey(p.Service__c)) {
                p.SummaryStatus__c = System.Label.PendingPayments + '\n';
                for (Payment__c pa : paymentsByServiceId.get(p.Service__c)) {
                    if (pa.ScheduledDate__c != null) {
                        Datetime sd = Datetime.newInstance(pa.ScheduledDate__c.year(), pa.ScheduledDate__c.month(), pa.ScheduledDate__c.day());
                        p.SummaryStatus__c += '\n' + sd.format('dd/MM/YYYY') + ' - ' + pa.PaymentAmount__c + '€';
                    } else {
                        p.SummaryStatus__c += '\n' + pa.PaymentAmount__c + '€';
                    }
                }

            } else {
                p.SummaryStatus__c = System.Label.PaymentsComplete;
            }
        }
    }

    public static void updatePaymentDate(List<Payment__c> payments, Map<Id, Payment__c> priorValues) {
        if (payments == null) {
            return;
        }

        Map<Id, Payment__c> previous = priorValues == null
            ? new Map<Id, Payment__c>()
            : priorValues;

        for (Payment__c p : payments) {
            if (p == null) {
                continue;
            }

            Payment__c oldP = previous.get(p.Id);
            Boolean becamePaid = p.Status__c == '03' && (oldP == null || oldP.Status__c != '03');
            if (becamePaid && p.PaymentDate__c == null) {
                p.PaymentDate__c = System.today();
            }
        }
    }

    public static void enqueueRevisoIntegration(List<Id> paymentIds) {
        if (paymentIds == null || paymentIds.isEmpty()) {
            return;
        }

        final Integer BATCH_SIZE = 30;
        
        for (Integer i = 0; i < paymentIds.size(); i += BATCH_SIZE) {
            List<Id> batch = new List<Id>();
            Integer endIndex = Math.min(i + BATCH_SIZE, paymentIds.size());
            
            for (Integer j = i; j < endIndex; j++) {
                batch.add(paymentIds[j]);
            }
            
            System.enqueueJob(new PaymentToRevisoFlow(batch, PaymentToRevisoFlow.FlowAction.CHARGE));
        }
    }

    public static void enqueueRevisoRefund(List<Id> paymentIds) {
        if (paymentIds == null || paymentIds.isEmpty()) {
            return;
        }

        final Integer BATCH_SIZE = 30;
        
        for (Integer i = 0; i < paymentIds.size(); i += BATCH_SIZE) {
            List<Id> batch = new List<Id>();
            Integer endIndex = Math.min(i + BATCH_SIZE, paymentIds.size());
            
            for (Integer j = i; j < endIndex; j++) {
                batch.add(paymentIds[j]);
            }
            
            System.enqueueJob(new PaymentToRevisoFlow(batch, PaymentToRevisoFlow.FlowAction.REFUND));
        }
    }


}