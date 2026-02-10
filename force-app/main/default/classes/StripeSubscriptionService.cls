public with sharing class StripeSubscriptionService {

    private static StripeSubscriptionSelector stripeSubscriptionSelector = new StripeSubscriptionSelector();

    public enum SubscriptionStatus {
        Activo,
        CanceladoCliente,
        CanceladoPago,
        Reembolsado,
        Expirado
    }

    private static final Map<SubscriptionStatus, String> STATUS_TO_PICKLIST =
        new Map<SubscriptionStatus, String>{
            SubscriptionStatus.Activo           => 'Activo',
            SubscriptionStatus.CanceladoCliente=> 'Cancelado Cliente',
            SubscriptionStatus.CanceladoPago   => 'Cancelado Pago',
            SubscriptionStatus.Reembolsado     => 'Reembolsado',
            SubscriptionStatus.Expirado        => 'Expirado'
        };

    private static String toPicklistValue(SubscriptionStatus status) {
        if (status == null) return null;
        return STATUS_TO_PICKLIST.get(status);
    }

    public static SubscriptionStatus fromPicklistValue(String value) {
        if (String.isBlank(value)) return null;
        for (SubscriptionStatus status : STATUS_TO_PICKLIST.keySet()) {
            if (STATUS_TO_PICKLIST.get(status) == value) {
                return status;
            }
        }
        return null;
    }

    public interface StripeSubscriptionServiceInterface {
        StripeSubscription__c  upsertSubscription(StripeSubscriptionService.UpsertDTO dto, fflib_SObjectUnitOfWork uow);
        void markCancelled   (StripeSubscriptionService.CancelDTO dto);
        StripeSubscription__c  getActiveForAccount(Id accountId);
    }

    public class UpsertDTO {
        @AuraEnabled public Id accountId;
        @AuraEnabled public Id opportunityId;
        @AuraEnabled public String stripeId;
        @AuraEnabled public String stripePlanId;
        @AuraEnabled public String planName;
        @AuraEnabled public Decimal amount;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date nextRenewalDate;
        @AuraEnabled public SubscriptionStatus status;
    }


    public class CancelDTO {
        public String stripeId;
        public SubscriptionStatus status;
        public String cancelReason;  
        public Date   endDate;
    }
    

    public without sharing class StripeSubscriptionServiceImpl implements StripeSubscriptionServiceInterface {

    public StripeSubscription__c upsertSubscription(UpsertDTO data, fflib_SObjectUnitOfWork uow) {
        validateUpsertDTO(data);

        List<StripeSubscription__c> subs =
        stripeSubscriptionSelector.selectByStripeId(
            new Set<String>{ data.stripeId }
        );

        StripeSubscription__c sub = subs.isEmpty() ? null : subs[0];
        Boolean isNew = (sub == null);

        if (isNew) {
            sub = new StripeSubscription__c();
            sub.StripeId__c = data.stripeId;
            sub.StartDate__c = data.startDate;
            sub.OpportunityId__c = data.opportunityId;
        }

        sub.AccountId__c      = data.accountId;
        sub.PlanName__c       = data.planName;
        sub.Amount__c         = data.amount;
        sub.NextRenewalDate__c= data.nextRenewalDate;
        sub.SubscriptionStatus__c = toPicklistValue(data.status);

        if (isNew) {
            uow.registerNew(sub);
        } else {
            uow.registerDirty(sub);
        }
        return sub;
    }


    public void markCancelled(CancelDTO data) {
        validateCancelDTO(data);
        List<StripeSubscription__c> subs =
        stripeSubscriptionSelector.selectByStripeId(
            new Set<String>{ data.stripeId }
        );

        StripeSubscription__c sub = subs.isEmpty() ? null : subs[0];
        if (sub == null) return; 

        sub.SubscriptionStatus__c       = toPicklistValue(data.status);
        sub.CancelReason__c = data.cancelReason;
        sub.EndDate__c      = data.endDate != null ? data.endDate : Date.today();
        update sub;
    }

    public  StripeSubscription__c getActiveForAccount(Id accountId){
        List<StripeSubscription__c> subs =
        (new StripeSubscriptionSelector())
            .selectActiveByAccountId(new Set<Id>{ accountId });

    String ACTIVE = toPicklistValue(SubscriptionStatus.Activo);
    for (StripeSubscription__c s : subs) {
        if (s.SubscriptionStatus__c == ACTIVE) return s;
    }
    return null;
    }

    private void validateUpsertDTO(UpsertDTO dto) {
        if (dto == null || String.isBlank(dto.stripeId)) {
            throw new AuraHandledException('stripeId es obligatorio');
        }
        if (dto.accountId == null) {
            throw new AuraHandledException('accountId es obligatorio');
        }
        if (dto.status == null) {
            dto.status = SubscriptionStatus.Activo;
        }
        if (String.isBlank(toPicklistValue(dto.status))) {
            throw new AuraHandledException('status no es válido');
        }
    }

    private void validateCancelDTO(CancelDTO dto) {
        if (dto == null || String.isBlank(dto.stripeId)) {
            throw new AuraHandledException('stripeId es obligatorio');
        }
        if (dto.status == null) {
            throw new AuraHandledException('status es obligatorio');
        }
        if (String.isBlank(toPicklistValue(dto.status))) {
            throw new AuraHandledException('status no es válido');
        }
    }
    }
}