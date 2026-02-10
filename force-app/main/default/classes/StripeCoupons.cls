public without sharing class StripeCoupons extends Stripe {

    private static final String COUPONS_URL_PATH = '/v1/coupons';
    private static final String COUPON_DISCOUNT_DURATION = 'once';
    private static final DiscountSettings__c discountSettings = DiscountSettings__c.getOrgDefaults();

    public Coupon createCoupon(String discountCode, String name) {
        requestParameters = new Map<String, String> {
            'name' => name,
            'id' => discountCode,
            'max_redemptions' => String.valueOf((Integer) discountSettings.MaxRedemptions__c),
            'percent_off' =>  String.valueOf(discountSettings.Discount__c),
            'duration' => COUPON_DISCOUNT_DURATION
        };
        HttpRequest request = generateHttpRequest();
        request.setMethod(Util.HTTP_POST);
        request.setEndpoint(composeEndpoint(COUPONS_URL_PATH));
        HttpResponse response = sendRequest(request);
        return (Coupon) JSON.deserialize(response.getBody(), Coupon.class);
    }

    public class Coupon {

        public String id;
        public String duration;
        public Decimal created;
        public Decimal percent_off;
        public String name;
        public Boolean valid;
        public Integer times_redeemed;
    }
}