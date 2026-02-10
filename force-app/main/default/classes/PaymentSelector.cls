public without sharing class PaymentSelector extends fflib_SObjectSelector {

    public Schema.SObjectType getSObjectType() {
        return Payment__c.SObjectType;
    }

    public List<Schema.SObjectField> getSObjectFieldList() {
        return new List<Schema.SObjectField>{
            Payment__c.Id,
            Payment__c.Name,
            Payment__c.PaymentAmount__c,
            Payment__c.PaymentDate__c,
            Payment__c.PaymentMethod__c,
            Payment__c.Status__c,
            Payment__c.Pedido__c,
            Payment__c.Account__c,
            Payment__c.Service__c,
            Payment__c.Stripe_Fee__c,
            Payment__c.Stripe_Dispute_Fee__c,
            Payment__c.Reviso_Invoice_Number__c,
            Payment__c.Reviso_Status__c,
            Payment__c.Origin__c
        };
    }

    public List<Payment__c> selectById(Set<Id> idSet) {
        return (List<Payment__c>) Database.query(
            newQueryFactory()
                .setCondition('Id IN :idSet')
                .toSOQL()
        );
    }

    public List<Payment__c> selectForRevisoProcessing(Set<Id> paymentIds, String statusFilter) {
        if (paymentIds == null || paymentIds.isEmpty()) {
            return new List<Payment__c>();
        }

        String condition = 'WHERE Id IN :paymentIds';
        if (!String.isBlank(statusFilter)) {
            condition += ' AND Status__c = :statusFilter';
        }

        String soql =
            'SELECT Id, Name, PaymentAmount__c, PaymentDate__c, PaymentMethod__c, Status__c, Pedido__c,' +
            ' Stripe_Fee__c, Reviso_Invoice_Number__c, Reviso_Status__c,' +
            ' Stripe_Dispute_Fee__c,' +
            ' Account__c, Account__r.Name, Account__r.PersonMailingStreet, Account__r.PersonMailingPostalCode,' +
            ' Account__r.PersonMailingCity, Account__r.PersonMailingCountry, Account__r.PersonEmail,' +
            ' Account__r.Phone, Account__r.DNI__pc, Account__r.Customer_Reviso_Number__c,' +
            ' Account__r.CampmanyPremiumUser__pc, Account__r.Origen_de_la_oportunidad__pc,' +
            ' Origin__c,' +
            ' Pedido__r.Departamento__c, Pedido__r.Clase_Servicio__c, Pedido__r.Type__c, Pedido__r.productNumber__c,' +
            ' Service__r.Precio__c, Service__r.HonorariosIVA__c, Service__r.ContractLawyer__r.City_custom__c' +
            ' FROM Payment__c ' + condition;

        return (List<Payment__c>) Database.query(soql);
    }

    public Payment__c selectForInvoicePdf(Id paymentId) {
        if (paymentId == null) {
            return null;
        }
        List<Payment__c> results = selectForRevisoProcessing(new Set<Id>{ paymentId }, null);
        return results.isEmpty() ? null : results[0];
    }
}