public with sharing class WonCaseFinalFeesController {
    
    @AuraEnabled(cacheable=true)
    public static Services__c getServiceByOpportunity(Id opportunityId) {
        if (opportunityId == null) {
            return null;
        }
        
        List<Services__c> services = [
            SELECT
                Id,
                PricingModel__c,
                SuccessPercentage__c,
                Payments__c,
                ScheduledDate__c,
                PaymentMethod__c,
                Iban__c,
                Account__c
            FROM Services__c
            WHERE Oportunidad__c = :opportunityId
            LIMIT 1
        ];
        
        return services.isEmpty() ? null : services[0];
    }

   public class PaymentDTO {
    @AuraEnabled public Id pedidoId;
    @AuraEnabled public Id accountId;
    @AuraEnabled public Decimal amount;
    @AuraEnabled public Date paymentDate;
    @AuraEnabled public String status;
    @AuraEnabled public String paymentMethod;
    @AuraEnabled public Id serviceId;
    @AuraEnabled public Map<String,Object> extras; // opcional desde LWC
}

@AuraEnabled
public static Map<String,Object> savePaymentsDtos(List<PaymentDTO> dtos){
    Map<String,Object> res = new Map<String,Object>();
    if (dtos == null || dtos.isEmpty()){
        res.put('success', false);
        res.put('error', 'No se han recibido pagos.');
        return res;
    }

    // 1) Mapear y validar
    List<Payment__c> toInsert = new List<Payment__c>();
    for (PaymentDTO d : dtos){
        validate(d);
        // defaults
        if (d.paymentDate == null) d.paymentDate = Date.today();
        if (String.isBlank(d.status)) d.status = '01';

        Payment__c p = new Payment__c(
            Pedido__c        = d.pedidoId,
            Account__c       = d.accountId,
            PaymentAmount__c = d.amount,
            PaymentDate__c   = d.paymentDate,
            Status__c        = d.status,
            PaymentMethod__c = d.paymentMethod,
            Service__c       = d.serviceId
        );

        // Copia dinámica de extras
        if (d.extras != null && !d.extras.isEmpty()){
            Map<String,Schema.SObjectField> fMap =
                Payment__c.SObjectType.getDescribe().fields.getMap();
            for (String k : d.extras.keySet()){
                if (fMap.containsKey(k)) p.put(k, d.extras.get(k));
            }
        }
        toInsert.add(p);
    }

    // 2) Insert parcial y recopilación de resultados
    Database.SaveResult[] sr = Database.insert(toInsert, /* allOrNone */ false);

    List<Id> okIds = new List<Id>();
    List<Map<String,String>> errs = new List<Map<String,String>>();
    for (Integer i = 0; i < sr.size(); i++){
        if (sr[i].isSuccess()){
            okIds.add(sr[i].getId());
        } else {
            String msg = '';
            for (Database.Error e : sr[i].getErrors()){
                msg += (msg == '' ? '' : ' | ') + e.getMessage();
            }
            errs.add(new Map<String,String>{
                'index' => String.valueOf(i),
                'error' => msg
            });
        }
    }

    res.put('success', errs.isEmpty());
    res.put('paymentIds', okIds);
    if (!errs.isEmpty()) res.put('errors', errs);
    return res;
}

private static void validate(PaymentDTO dto){
    if (dto == null)                throw new IllegalArgumentException('DTO nulo');
    if (dto.accountId == null)      throw new IllegalArgumentException('accountId req.');
    if (dto.amount == null)         throw new IllegalArgumentException('amount req.');
}
}