public without sharing class Payments {
    
    private static final String STATUS_CHARGED = '03';
    private static final String STATUS_REFUNDED = 'Devuelto';    
    public class PaymentAmounts implements TriggerAction.AfterUpdate,
                                         TriggerAction.AfterInsert,
                                         TriggerAction.AfterDelete,
                                         TriggerAction.AfterUndelete {
        
        private List<Payment__c> filterNonStripe(List<Payment__c> records) {
            List<Payment__c> result = new List<Payment__c>();
            if (records == null) {
                return result;
            }
            
            for (Payment__c p : records) {
                if (p == null) continue;
                if (p.Origin__c == 'Stripe') continue;
                result.add(p);
            }
            return result;
        }
        
        public void afterUpdate(List<Payment__c> newList, List<Payment__c> oldList) {
            if (newList == null || newList.isEmpty()) {
                return;
            }
            
            Map<Id, Payment__c> oldMap = new Map<Id, Payment__c>(oldList);
            List<Payment__c> payments = new List<Payment__c>();
            
            for (Payment__c p : newList) {
                Payment__c oldP = oldMap.get(p.Id);
                if (oldP == null) {
                    payments.add(p);
                } else if (
                    p.PaymentAmount__c != oldP.PaymentAmount__c ||
                    p.Status__c        != oldP.Status__c
                ) {
                    payments.add(p);
                }
            }
            
            payments = filterNonStripe(payments);
            if (!payments.isEmpty()) {
                PaymentService.updateParentPedido(payments);
            }
        }
        
        public void afterInsert(List<Payment__c> newList) {
            List<Payment__c> payments = filterNonStripe(newList);
            if (!payments.isEmpty()) {
                PaymentService.updateParentPedido(payments);
            }
        }
        
        public void afterDelete(List<Payment__c> oldList) {
            List<Payment__c> payments = filterNonStripe(oldList);
            if (!payments.isEmpty()) {
                PaymentService.updateParentPedido(payments);
            }
        }
        
        public void afterUndelete(List<Payment__c> newList) {
            List<Payment__c> payments = filterNonStripe(newList);
            if (!payments.isEmpty()) {
                PaymentService.updateParentPedido(payments);
            }
        }
    }
    
    public class PaymentDate implements TriggerAction.BeforeUpdate, TriggerAction.BeforeInsert {
        public void beforeInsert(List<Payment__c> newList) {
            PaymentService.updatePaymentDate(newList, new Map<Id,Payment__c>());
        }
        
        public void beforeUpdate(List<Payment__c> newList, List<Payment__c> oldList) {
            PaymentService.updatePaymentDate(newList, new Map<Id,Payment__c>(oldList));
        }
    }
    
    public class PaymentNotifications implements TriggerAction.AfterUpdate, TriggerAction.AfterInsert {
        public void afterUpdate(List<Payment__c> newList, List<Payment__c> oldList) {
            //PaymentService.paymentNotifications(newList, new Map<Id, Payment__c>(oldList));
        }
        
        public void afterInsert(List<Payment__c> newList) {
            //PaymentService.paymentNotifications(newList, new Map<Id, Payment__c>());
        }
    }
    
    public class SetSummaryStatus implements TriggerAction.BeforeUpdate, TriggerAction.BeforeInsert {
        public void beforeInsert(List<Payment__c> newList) {
            PaymentService.setSummaryStatus(newList, new Map<Id,Payment__c>());
        }
        
        public void beforeUpdate(List<Payment__c> newList, List<Payment__c> oldList) {
            PaymentService.setSummaryStatus(newList, new Map<Id,Payment__c>(oldList));
        }
    }
    
    public class PaymentChargedFieldsValidator implements TriggerAction.BeforeUpdate {
        private final String STATUS_CHARGED = '03';
        private final String ORIGIN_STRIPE = 'Stripe';
        
        public void beforeUpdate(List<Payment__c> newList, List<Payment__c> oldList) {
            if (newList == null || newList.isEmpty()) {
                return;
            }
            
            Map<Id, Payment__c> oldMap = oldList != null
                ? new Map<Id, Payment__c>(oldList)
                : new Map<Id, Payment__c>();
            
            Map<Id, Payment__c> toValidate = new Map<Id, Payment__c>();
            Set<Id> serviceIds = new Set<Id>();
            
            for (Payment__c payment : newList) {
                if (payment == null || payment.Id == null) {
                    continue;
                }

                if (payment.Origin__c == ORIGIN_STRIPE) {
                    continue;
                }
                
                String newStatus = payment.Status__c;
                String oldStatus = oldMap.containsKey(payment.Id)
                    ? oldMap.get(payment.Id).Status__c
                    : null;
                
                if (newStatus == STATUS_CHARGED && newStatus != oldStatus) {
                    toValidate.put(payment.Id, payment);
                    if (payment.Service__c != null) {
                        serviceIds.add(payment.Service__c);
                    }
                }
            }
            
            if (toValidate.isEmpty()) {
                return;
            }
            
            Map<Id, Services__c> servicesById = serviceIds.isEmpty()
                ? new Map<Id, Services__c>()
                : new Map<Id, Services__c>([
                    SELECT Id, ContractLawyer__c
                    FROM Services__c
                    WHERE Id IN :serviceIds
                ]);
            
            for (Payment__c payment : toValidate.values()) {
                if (payment.Service__c == null) {
                    payment.addError('Para marcar el pago como cobrado es necesario informar el Servicio relacionado.');
                    continue;
                }
                
                Services__c serviceRecord = servicesById.get(payment.Service__c);
                if (serviceRecord == null || serviceRecord.ContractLawyer__c == null) {
                    payment.addError('El Servicio asociado debe tener asignado un abogado antes de marcar el pago como cobrado.');
                }
            }
        }
    }
    
    public class PaymentRevisoDispatcher implements TriggerAction.AfterUpdate {
        
        private String STATUS_CHARGED = '03';
        
        public void afterUpdate(List<Payment__c> newList,
        List<Payment__c> oldList) {
            
            Map<Id,Payment__c> oldMap = new Map<Id,Payment__c>(oldList);
            List<Id> chargedIds = new List<Id>();
            
            for (Payment__c p : newList) {
                if (p.Status__c == STATUS_CHARGED &&
                oldMap.get(p.Id)?.Status__c != STATUS_CHARGED) {
                    chargedIds.add(p.Id);
                }
            }
            if (!chargedIds.isEmpty()) {
                PaymentService.enqueueRevisoIntegration(chargedIds);
            }
        }
    }
    
    public class PaymentRefundDispatcher implements TriggerAction.AfterUpdate {
        
        private String STATUS_CHARGED  = '03';
        private String STATUS_REFUNDED = 'Devuelto';
        
        public void afterUpdate(List<Payment__c> newList, List<Payment__c> oldList) {
            if (newList == null || newList.isEmpty()) {
                return;
            }
            
            Map<Id, Payment__c> oldMap = (oldList != null)
                ? new Map<Id, Payment__c>(oldList)
                : new Map<Id, Payment__c>();
            
            List<Id> refundIds = new List<Id>();
            List<Payment__c> toUpdate = new List<Payment__c>();
            
            for (Payment__c payment : newList) {
                if (payment == null || payment.Id == null) continue;
                
                Payment__c oldPayment = oldMap.get(payment.Id);
                if (oldPayment == null) continue;
                
                Boolean wasCharged     = oldPayment.Status__c == STATUS_CHARGED;
                Boolean nowRectified   = payment.Rectified__c == true;
                Boolean wasNotRectified = oldPayment.Rectified__c != true;
                
                if (wasCharged && nowRectified && wasNotRectified) {
                    refundIds.add(payment.Id);
                    if (payment.Status__c != STATUS_REFUNDED) {
                        toUpdate.add(new Payment__c(
                            Id = payment.Id,
                            Status__c = STATUS_REFUNDED
                        ));
                    }
                }
            }

            if (!toUpdate.isEmpty()) {
                update toUpdate;
            }
            
            if (!refundIds.isEmpty()) {
                PaymentService.enqueueRevisoRefund(refundIds);
            }
        }
    }
}