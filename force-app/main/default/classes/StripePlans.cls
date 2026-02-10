public inherited sharing class StripePlans extends Stripe {

    private static final String URL_PATH_PLAN = '/v1/plans';

    public StripePlans() {
        super();
    }

    public PlanListResponse listPlans() {
        HttpRequest request = this.generateHTTPRequest();
        request.setEndpoint(composeEndpoint(URL_PATH_PLAN));
        request.setMethod(Util.HTTP_GET);
        HttpResponse response = sendRequest(request);
        return (PlanListResponse)JSON.deserialize(response.getBody(), PlanListResponse.class);
    }
    
    public class PlanListResponse {

        public String url;
        public Boolean has_more;
        public List<Plan> data;
    }

    public class Plan {
        
        public String id;
        public Decimal amount;
        public Boolean active;
        public String product;
    }
}