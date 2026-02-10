public without sharing class StripePaymentMehods extends Stripe {

    private static final String URL_PATH_PAYMENT_METHODS = '/v1/payment_methods';
    private static final String URL_PATH_ATTACH_PAYMENT_METHODS = '/attach';
    private static final String PAYMENT_TYPE_CREDIT_CARD = 'card';
    private static final String DUMMY_CARD_NUMBER_PREFIX = 'XXXXXXXXXXXX';

    public StripePaymentMehods() {
        super();
    }

    public static String pushPaymentMethod(CreditCard creditCard) {
        StripePaymentMehods connector = new StripePaymentMehods();
        PaymentMethodPostResponse PaymentMethodPostResponse = connector.upsertPaymentMethod(creditCard);
        connector.attachPaymentMethod(PaymentMethodPostResponse.id, creditCard.userId);
        return PaymentMethodPostResponse.id;
    }
    
    public List<CreditCard> getCustomerPaymentMethods(String customerId) {
        List<CreditCard> creditCards = new List<CreditCard>();
        HttpResponse response = sendRequest(generatePaymentMethodListRequest(customerId));
        PaymentMethodList paymentMethodList = (PaymentMethodList) JSON.deserialize(response.getBody(), PaymentMethodList.class);
        for (PaymentMethod paymentMethod : paymentMethodList.data) {
            if (paymentMethod.isCreditCard()) {
                creditCards.add(paymentMethod.getCreditCard());
            }
        }
        return creditCards;
    }

    private HttpRequest generatePaymentMethodListRequest(String customerId) {
        setPaymentMethodsQueryParameters(customerId); 
        HttpRequest request = generateHTTPRequest();
        request.setEndpoint(composeEndpoint(URL_PATH_PAYMENT_METHODS));
        request.setMethod(Util.HTTP_GET);
        return request;
    }

    private void setPaymentMethodsQueryParameters(String customerId) {
        queryParameters = new Map<String, String> {
            'type' => PAYMENT_TYPE_CREDIT_CARD,
            'customer' => customerId
        };
    }

    public PaymentMethodPostResponse upsertPaymentMethod(CreditCard creditCard) {
        setCreditCardPostRequestParameters(creditCard);
        HttpRequest request = generateHTTPRequest();
        request.setEndpoint(composeEndpoint(getPaymentMethodsEndpoint(creditCard)));
        request.setMethod(Util.HTTP_POST);
        HttpResponse response = sendRequest(request);
        return (PaymentMethodPostResponse) JSON.deserialize(response.getBody(), PaymentMethodPostResponse.class) ;
    }

    private void setCreditCardPostRequestParameters(CreditCard creditCard) {
        requestParameters = new Map<String, String> {
            'type' => PAYMENT_TYPE_CREDIT_CARD,
            'card[number]' => creditCard.cardNumber,
            'card[exp_month]' => creditCard.expiryMonth,
            'card[exp_year]' => creditCard.expiryYear,
            'card[cvc]' => creditCard.cvc
        };
    }

    private String getPaymentMethodsEndpoint(CreditCard creditCard) {
        if (String.isNotBlank(creditCard.id)) {
            return URL_PATH_PAYMENT_METHODS + Util.URL_PATH_SEPARATOR + creditCard.id;
        }
        return URL_PATH_PAYMENT_METHODS;
    }

    public void attachPaymentMethod(String paymentMethodId, String customerId) {
        requestParameters = new Map<String, String> {
            'customer' => customerId
        };
        HttpRequest request = generateHTTPRequest();
        request.setEndpoint(composeEndpoint(URL_PATH_PAYMENT_METHODS + Util.URL_PATH_SEPARATOR 
                + paymentMethodId + URL_PATH_ATTACH_PAYMENT_METHODS));
        request.setMethod(Util.HTTP_POST);
        sendRequest(request);
    }

    public class PaymentMethodList {

        public List<PaymentMethod> data;
    }

    public class PaymentMethod {
        
        public String id;
        public CardResponse card;
        public String type;
        public String customer;

        public Boolean isCreditCard() {
            return this.card != null && this.type == PAYMENT_TYPE_CREDIT_CARD;
        }

        public CreditCard getCreditCard() {
            return new CreditCard(this);
        }
    }

    public class CardResponse {

        public Integer exp_month;
        public Integer exp_year;
        public String last4;
    }

    public class CreditCard {

        public String cardHolderName;
        public String cardNumber;
        public String expiryMonth;
        public String expiryYear;
        public String cvc;
        public String id;
        public String userId;

        public CreditCard() {}

        public CreditCard(User user) {
            this.userId = user.StripeId__c;
            this.cardHolderName = user.CreditCardNumber__c;
            this.cardNumber = user.CardHolderName__c;
            this.expiryMonth = user.ExpiryMonth__c;
            this.expiryYear = user.ExpiryYear__c;
            this.cvc = user.CVC__c;
        }

        public CreditCard(PaymentMethod paymentMethod) {
            this.id = paymentMethod.id;
            this.userId = paymentMethod.customer;
            this.expiryMonth = String.valueOf(paymentMethod.card.exp_month);
            this.expiryYear = String.valueOf(paymentMethod.card.exp_year);
            this.cardNumber = createDummyCardNumber(paymentMethod.card.last4);
        }

        private String createDummyCardNumber(String last4Digits) {
            return DUMMY_CARD_NUMBER_PREFIX + last4Digits;
        }
    }


    public class PaymentMethodPostResponse {
        
        public String id;
    }
}