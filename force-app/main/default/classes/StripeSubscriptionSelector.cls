public without sharing class StripeSubscriptionSelector
extends fflib_SObjectSelector {
    
    public Schema.SObjectType getSObjectType() {
        return StripeSubscription__c.SObjectType;
    }
    
    public List<Schema.SObjectField> getSObjectFieldList() {
        return new List<Schema.SObjectField>{
            StripeSubscription__c.Id,
            StripeSubscription__c.AccountId__c,
            StripeSubscription__c.StripeId__c,
            StripeSubscription__c.PlanName__c,
            StripeSubscription__c.Amount__c,
            StripeSubscription__c.NextRenewalDate__c,
            StripeSubscription__c.SubscriptionStatus__c,
            StripeSubscription__c.Status__c,
            StripeSubscription__c.EndDate__c
        };
    }
    
    public List<StripeSubscription__c> selectActiveByAccountId(Set<Id> accountIds){

        return (List<StripeSubscription__c>) Database.query(
            newQueryFactory()
            .setCondition('AccountId__c IN :accountIds ' +
            'AND Status__c = \'Activo\'')
            .toSoql()
            );

         
    }
    
    
    public List<StripeSubscription__c> selectByStripeId(Set<String> stripeIds){
        return (List<StripeSubscription__c>) Database.query(
            newQueryFactory()
            .setCondition('StripeId__c IN :stripeIds')
            .toSoql()
            );
    }

    public List<StripeSubscription__c> selectActiveByAccountIdExcludingStripeId(Set<Id> accountIds, String stripeIdToExclude){
        String condition = 'AccountId__c IN :accountIds AND Status__c = \'Activo\'';
        if (!String.isBlank(stripeIdToExclude)) {
            condition += ' AND StripeId__c != :stripeIdToExclude';
        }
        return (List<StripeSubscription__c>) Database.query(
            newQueryFactory()
            .setCondition(condition)
            .toSoql()
        );
    }
}