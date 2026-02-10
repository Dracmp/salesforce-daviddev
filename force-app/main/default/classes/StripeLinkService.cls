public without sharing class StripeLinkService {
    @AuraEnabled
    public static StripeApiService.StripeCheckoutSession generateUrl(Id opportunityId) {

        if (String.isBlank(opportunityId)) {
            return null;
        }

        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT
                Id,
                AccountId,
                Discount__c,
                Account.PersonEmail,
                Account.StripeId__pc, (
                    SELECT Id, PricebookEntry.StripePriceId__c
                    FROM OpportunityLineItems
                )
            FROM Opportunity
            WHERE
                Id = :opportunityId AND
                IsClosed = false
        ]);

        if (opportunities.isEmpty() || opportunities[0].OpportunityLineItems.size() != 1) {
            return null;
        }

        return StripeApiService.getCheckoutSession(
            new Account(
                Id = opportunities[0].AccountId,
                PersonEmail = opportunities[0].Account.PersonEmail,
                StripeId__pc = opportunities[0].Account.StripeId__pc
            ),
            opportunities[0].OpportunityLineItems[0].PricebookEntry.StripePriceId__c,
            opportunityId,
            opportunities[0].Discount__c
        );
    }
}