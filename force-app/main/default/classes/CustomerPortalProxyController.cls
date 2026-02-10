public inherited sharing class CustomerPortalProxyController {

    private static final String ERROR_MISSING_URL = 'Missing Customer Portal URL.';

    @RemoteAction 
    public static RemoteActionResponse getPortalURL(String returnURL) {
        try {
            Account customerAccount = [SELECT Id, Name, StripeId__pc FROM Account WHERE Id IN 
                    (SELECT AccountId FROM User WHERE Id =: UserInfo.getUserId()) AND StripeId__pc <> NULL];
            StripeCustomerPortal connector = new StripeCustomerPortal();
            StripeCustomerPortal.Session session = connector.createCustomerPortalSession(customerAccount.StripeId__pc, returnURL);
            if (String.isBlank(session.url)) {
                return new RemoteActionResponse(RemoteActionResponse.ERROR, ERROR_MISSING_URL);
            }
            return new RemoteActionResponse(RemoteActionResponse.SUCCESS, session.url);
        } catch(Exception e) {
            return new RemoteActionResponse(RemoteActionResponse.ERROR, e.getMessage());
        }
    }
}