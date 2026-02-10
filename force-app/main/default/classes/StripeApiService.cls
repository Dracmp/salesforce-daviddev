public without sharing class StripeApiService {
    private static final String URI;
    private static final String API_VERSION = '2023-10-16';
    private static final String CONTENT_TYPE = 'application/x-www-form-urlencoded';

    static {
        System.Domain domainInfo = System.DomainParser.parse(URL.getOrgDomainUrl());
        String suffix = domainInfo.getSandboxName();

        URI = 'callout:' + (String.isBlank(suffix) ? 'StripeApi' : 'StripeApiTestMode');
    }

    public static Map<String, StripeProductData> getProducts() {
        Map<String, StripeProductData> products = new Map<String, StripeProductData>();

        String endPoint = URI + '/v1/products';

        HttpRequest req = new HttpRequest();
        req.setEndPoint(endPoint);
        req.setMethod('GET');
        req.setHeader('Stripe-Version', API_VERSION);
        req.setHeader('Authorization', 'Bearer ' + '{!$Credential.Password}');
        req.setHeader('Content-Type', CONTENT_TYPE);

        Http http = new Http();
        HTTPResponse res = http.send(req);

        System.debug(req);

        if (res.getStatusCode() == 200) {
            StripeProducts deserializedResponse = (StripeProducts) JSON.deserialize(
                res.getBody(),
                StripeProducts.class
            );

            if (deserializedResponse.data != null) {
                for (StripeProductData pd : deserializedResponse.data) {
                    if (pd.metadata?.get('salesforce_visible') == 'true') {
                        products.put(pd.id, pd);
                    }
                }
            }
        } else {
            System.debug(res.getBody());
        }

        return products;
    }

    public static List<StripePriceData> getPrices(Set<String> productIds) {
        List<StripePriceData> prices = new List<StripePriceData>();

        String endPoint = URI + '/v1/prices?limit=100';

        HttpRequest req = new HttpRequest();
        req.setEndPoint(endPoint);
        req.setMethod('GET');
        req.setHeader('Stripe-Version', API_VERSION);
        req.setHeader('Authorization', 'Bearer ' + '{!$Credential.Password}');
        req.setHeader('Content-Type', CONTENT_TYPE);

        Http http = new Http();
        HTTPResponse res = http.send(req);

        Boolean hasMore = false;

        if (res.getStatusCode() == 200) {
            StripePrices deserializedResponse = (StripePrices) JSON.deserialize(res.getBody(), StripePrices.class);

            if (deserializedResponse.data != null) {
                for (StripePriceData pd : deserializedResponse.data) {
                    if (productIds.contains(pd.product) && pd.active) {
                        prices.add(pd);
                    }
                }
            }

            hasMore = deserializedResponse.has_more;

            while (hasMore) {
                req.setEndpoint(endpoint + '&starting_after=' + prices[prices.size() - 1].id);
                res = http.send(req);

                if (res.getStatusCode() == 200) {
                    deserializedResponse = (StripePrices) JSON.deserialize(res.getBody(), StripePrices.class);

                    if (deserializedResponse.data != null) {
                        for (StripePriceData pd : deserializedResponse.data) {
                            if (productIds.contains(pd.product) && pd.active) {
                                prices.add(pd);
                            }
                        }
                    }

                    hasMore = deserializedResponse.has_more;
                }
            }
        } else {
            System.debug(res.getBody());
        }

        return prices;
    }

    @AuraEnabled(cacheable=true)
    public static List<StripeProductData> getProductsWithPrices() {
        Map<String, StripeProductData> products = getProducts();
        List<StripePriceData> prices = getPrices(products.keySet());

        for (StripePriceData price : prices) {
            if (String.isNotBlank(price.product) && products.containsKey(price.product)) {
                if (products.get(price.product).prices == null) {
                    products.get(price.product).prices = new List<StripePriceData>{ price };
                } else {
                    products.get(price.product).prices.add(price);
                }
            }
        }

        return products.values();
    }

    @AuraEnabled
    public static StripeCheckoutSession getCheckoutSession(Account a, String priceId, Id opportunityId, String coupon) {
        System.debug('Account ' + a);
        System.debug('PriceId' + priceId);

        String endPoint = URI + '/v1/checkout/sessions';
        String payload =
            'line_items[0][price]=' + priceId +
            '&line_items[0][quantity]=' + 1 +
            '&mode=subscription' +
            '&success_url=https://www.campmanyabogados.com/premium/checkout/thank-you' +
            '&client_reference_id=' + a.Id +
            '&locale=es' +
            '&cancel_url=https://www.campmanyabogados.com/premium/checkout' +
            '&subscription_data[metadata][opportunity_id]=' + opportunityId;

        if (String.isNotBlank(a.StripeId__pc)) {
            payload += '&customer=' + a.StripeId__pc;
        } else {
            payload += '&customer_email=' + a.PersonEmail;
        }

        if (String.isNotBlank(coupon)) {
            payload += '&discounts[0][coupon]=' + coupon;
        } else {
            payload += '&allow_promotion_codes=true';
        }

        HttpRequest req = new HttpRequest();
        req.setEndPoint(endPoint);
        req.setMethod('POST');
        req.setHeader('Stripe-Version', API_VERSION);
        req.setHeader('Authorization', 'Bearer ' + '{!$Credential.Password}');
        req.setHeader('Content-Type', CONTENT_TYPE);
        req.setBody(payload);

        Http http = new Http();
        HTTPResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            System.debug(res.getBody());
            StripeCheckoutSession deserializedResponse = (StripeCheckoutSession) JSON.deserialize(
                res.getBody(),
                StripeCheckoutSession.class
            );

            return deserializedResponse;
        } else {
            System.debug(res.getBody());
            return null;
        }
    }

    public class StripeProducts {
        @AuraEnabled
        public List<StripeProductData> data;
    }

    public class StripeProductData {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public Boolean active;
        @AuraEnabled
        public Map<String, String> metadata;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public List<StripePriceData> prices;
    }

    public class StripePrices {
        @AuraEnabled
        public List<StripePriceData> data;
        public Boolean has_more;
    }

    public class StripePriceData {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public Boolean active;
        @AuraEnabled
        public String product;
        @AuraEnabled
        public StripePriceRecurrence recurring;
        @AuraEnabled
        public Decimal unit_amount;
        @AuraEnabled
        public Map<String, String> metadata;
    }

    public class StripePriceRecurrence {
        @AuraEnabled
        public String interval;
        @AuraEnabled
        public Decimal interval_count;
    }

    public class StripeCheckoutSession {
        public String id;
        @AuraEnabled
        public String url;
    }
}