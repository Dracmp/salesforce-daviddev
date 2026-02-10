public inherited sharing class StripeSubscriptions extends Stripe {

    private static final String SUBSCRIPTION_URL_PATH = '/v1/subscriptions';
    private static final String REQUEST_PARAMETER_CUSTOMER = 'customer';
    private static final String REQUEST_PARAMETER_PLAN = 'items[0][plan]';
    private static final String QUERY_PARAMETER_STATUS_ALL = 'all';
    private static final String QUERY_PARAMETER_STATUS_ACTIVE = 'active';

    public StripeSubscriptions() {
        super();
    }

    public SubscriptionList getAllCustomerSubscriptions(String customerId) {
        return getCustomerSubscriptions(customerId, QUERY_PARAMETER_STATUS_ALL);
    }

    public SubscriptionList getActiveCustomerSubscriptions(String customerId) {
        return getCustomerSubscriptions(customerId, QUERY_PARAMETER_STATUS_ACTIVE);
    }

    public SubscriptionList getCustomerSubscriptions(String customerId, String subscriptionStatus) {
        queryParameters = new Map<String, String> {
            'customer' => customerId,
            'status' => subscriptionStatus
        };
        HttpRequest request = generateHttpRequest();
        request.setMethod(Util.HTTP_GET);
        request.setEndpoint(composeEndpoint(SUBSCRIPTION_URL_PATH));
        HttpResponse response = sendRequest(request);
        System.debug('response: ' + response.getBody());
        return (SubscriptionList) JSON.deserialize(response.getBody(), SubscriptionList.class);
    }

    public Subscription createSubscription(String customerId, String planId) {
        requestParameters = new Map<String, String> {
            'customer' => customerId,
            'items[0][plan]' => planId
        };
        HttpRequest request = generateHttpRequest();
        request.setMethod(Util.HTTP_POST);
        request.setEndpoint(composeEndpoint(SUBSCRIPTION_URL_PATH));
        HttpResponse response = sendRequest(request);
        return (Subscription) JSON.deserialize(response.getBody(), Subscription.class);
    }

    public Subscription cancelSubscription(String subscriptionId) {
        HttpRequest request = generateHttpRequest();
        request.setMethod(Util.HTTP_DELETE);
        request.setEndpoint(composeEndpoint(SUBSCRIPTION_URL_PATH + Util.URL_PATH_SEPARATOR + subscriptionId));
        HttpResponse response = sendRequest(request);
        return (Subscription) JSON.deserialize(response.getBody(), Subscription.class);
    }

    public Subscription unsubscribe(String subscriptionId) {
        requestParameters = new Map<String, String> {
            'cancel_at_period_end' => 'true'
        };
        HttpRequest request = generateHttpRequest();
        request.setMethod(Util.HTTP_POST);
        request.setEndpoint(composeEndpoint(SUBSCRIPTION_URL_PATH + Util.URL_PATH_SEPARATOR + subscriptionId));
        HttpResponse response = sendRequest(request);
        return (Subscription) JSON.deserialize(response.getBody(), Subscription.class);
    }

    public class SubscriptionList {

        public Boolean has_more;
        public List<Subscription> data;
    }

    public class Subscription {

        public String id;
        public String status;
        public Decimal created;
        public Decimal current_period_start;
        public Decimal current_period_end;
        public Integer days_until_due;
        public Decimal cancel_at;
        public Boolean cancel_at_period_end;
        public StripePlans.Plan plan;
    }

    public class SubscriptionItem {

        public String id;
        public StripePlans.Plan plan; 
    }
}