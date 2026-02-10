public without sharing class StripeCustomerPortal extends Stripe {

    private static final String CUSTOMER_PORTAL_URL_PATH = '/v1/billing_portal/sessions';

    public Session createCustomerPortalSession(String customerId, String returnURL) {
        requestParameters = new Map<String, String> {
            'customer' => customerId,
            'return_url' => returnURL
        };
        HttpRequest request = generateHttpRequest();
        request.setMethod(Util.HTTP_POST);
        request.setEndpoint(composeEndpoint(CUSTOMER_PORTAL_URL_PATH));
        HttpResponse response = sendRequest(request);
        return (Session) JSON.deserialize(response.getBody(), Session.class);
    }

    public class Session {

        public String id;
        public String configuration;
        public Integer created;
        public String customer;
        public Boolean livemode;
        public String on_behalf_oF;
        public String return_url;
        public String url;
    }
}