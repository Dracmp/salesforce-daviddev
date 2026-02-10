public without sharing class StripeCustomers extends Stripe {

    private static final String URL_PATH_CUSTOMERS = '/v1/customers';

    public StripeCustomers() {
        super();
    }

    public Customer getCustomer(String customerId) {
        HttpRequest request = generateCustomerGetRequest(customerId);
        HttpResponse response = sendRequest(request);
        return (Customer) JSON.deserialize(response.getBody(), Customer.class);
    } 

    private HttpRequest generateCustomerGetRequest(String customerId) {
        HttpRequest request = generateHTTPRequest();
        String endpoint = URL_PATH_CUSTOMERS + Util.URL_PATH_SEPARATOR + customerId;
        request.setEndpoint(composeEndpoint(endpoint));
        request.setMethod(Util.HTTP_GET);
        return request;
    }

    public void sendCustomer(Account account) {
        HttpRequest request = generateCustomerPostRequest(account);
        HttpResponse response = sendRequest(request);
        if (String.isBlank(account.StripeId__pc)) {
            Customer customer = (Customer) JSON.deserialize(response.getBody(), Customer.class);
            System.enqueueJob(new CustomerUpdateJob(account.Id, customer.id));
        }
    }

    private HttpRequest generateCustomerPostRequest(Account account) {
        requestParameters = new Map<String, String> {
            'metadata[SalesforceId]' => account.Id,
            'name' => composeAccountName(account),
            'phone' => account.Phone,
            'email' => account.PersonEmail
        };
        HttpRequest request = generateHTTPRequest();
        String endpoint = URL_PATH_CUSTOMERS;
        if (String.isNotBlank(account.StripeId__pc)) {
            endpoint += Util.URL_PATH_SEPARATOR + account.StripeId__pc;
        }
        request.setEndpoint(composeEndpoint(endpoint));
        request.setMethod(Util.HTTP_POST);
        return request;
    }

    public static String composeAccountName(Account account) {
        if (account.isPersonAccount) {
            if (String.isNotBlank(account.FirstName)) {
                return account.FirstName + ' ' + account.LastName;
            }
            return account.LastName;
        }
        return account.Name;
    }

    public class Customer {
        
        public String id;
        public String email;
        public String phone;
        public String name;
    }

    public class CustomerUpdateJob implements Queueable {

        private Id accountId;
        private String stripeId;

        public CustomerUpdateJob(Id accountId, String stripeId) {
            this.accountId = accountId;
            this.stripeId = stripeId;
        }

        public void execute(QueueableContext context) {
            update new Account(Id = accountId, StripeId__pc = stripeId);
        }
    }
}