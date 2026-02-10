public without sharing class UserProfileHeaderController {
    public static final String SUCCESS = 'success';
    public static final String WARNING = 'warning';
    public static final String ERROR = 'error';
    public static final String OK = 'OK';

    private static StripeSubscriptions stripeSubscriptionsManager  {
        get{
            if(stripeSubscriptionsManager == null){
                stripeSubscriptionsManager = new StripeSubscriptions();
            }
            return stripeSubscriptionsManager;
        }
        set;
    }

    private static Map<String, StripeProduct__mdt> stripeProducts {
        get{
            if(stripeProducts == null){
                stripeProducts = new Map<String, StripeProduct__mdt>();
                for(StripeProduct__mdt product : queryStripeProducts()){
                    stripeProducts.put(product.ProductId__c, product);
                }
            }
            return stripeProducts;
        }
        set;
    }

    private static List<StripeProduct__mdt> queryStripeProducts(){
        return [
            SELECT 
                Id, MasterLabel, DeveloperName, ProductId__c 
            FROM 
                StripeProduct__mdt
        ];
    }
    
    @AuraEnabled
    public static String getActiveSubscription() {
        try{
            List<Account> account = [SELECT Id, Name, StripeId__pc FROM Account WHERE Id IN (SELECT AccountId FROM User WHERE Id =: UserInfo.getUserId()) AND StripeId__pc <> NULL];
            if(!account.isEmpty()){
                StripeSubscriptions.Subscription currentSubscription;
                for(StripeSubscriptions.Subscription subscription : stripeSubscriptionsManager.getActiveCustomerSubscriptions(account[0].StripeId__pc).data) {
                    currentSubscription = subscription;
                    if (currentSubscription.cancel_at_period_end != true) {
                        break;
                    }
                }
                if (currentSubscription != null ) {
                    return JSON.serialize(new SubscriptionResponse(currentSubscription, stripeProducts.get(currentSubscription.plan.product)));
                }
            }
            return JSON.serialize(new SubscriptionResponse(SUCCESS, OK));
        } catch(Exception e){
            return JSON.serialize(new SubscriptionResponse(ERROR, e.getMessage()));
        }
    }

    @AuraEnabled
    public static String cancelSubscription(String subscriptionId){
        try{
            StripeSubscriptions.Subscription subscription = stripeSubscriptionsManager.unsubscribe(subscriptionId);
            if(subscription.cancel_at_period_end == true){
                insert new ActionHistoryItem__c(
                    Action__c = Label.CancelledRenewal + ' del producto ' + stripeProducts.get(subscription.plan.product).MasterLabel,
                    User__c = UserInfo.getUserId()
                );
            }
            return JSON.serialize(new SubscriptionResponse(subscription, stripeProducts.get(subscription.plan.product)));
        } catch(Exception e){
            return JSON.serialize(new SubscriptionResponse(ERROR, e.getMessage()));
        }
    }
    
    public class SubscriptionResponse{
        public String status;
        public String message;
        public StripeSubscriptions.Subscription subscription;
        public StripeProduct__mdt product;

        public SubscriptionResponse(StripeSubscriptions.Subscription subscription, StripeProduct__mdt product){
            this.subscription = subscription;
            this.status = UserProfileHeaderController.SUCCESS;
            this.message = UserProfileHeaderController.OK;
            this.product = product;
        }

        public SubscriptionResponse(StripeSubscriptions.Subscription subscription){
            this.subscription = subscription;
            this.status = UserProfileHeaderController.SUCCESS;
            this.message = UserProfileHeaderController.OK;
        }

        public SubscriptionResponse(String status, String message){
            this.status = status;
            this.message = message;
        }
    }

}