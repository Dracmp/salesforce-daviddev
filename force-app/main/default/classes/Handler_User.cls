public with sharing class Handler_User {

    private static final String COUPON_NAME_PREFIX = 'Invitación: ';
    private static final Integer MAX_COUPON_NAME_LENGTH = 40;
    private static Set<Id> processedIds; 
    private static DiscountSettings__c discountSettings = DiscountSettings__c.getOrgDefaults();
    private static Set<String> discountCodes {
        get {
            if (discountCodes == null) {
                discountCodes = new Set<String>();
                for (User user : getUsersWithDiscountCodes()) {
                    discountCodes.add(user.DiscountCode__c);
                }
            }
            return discountCodes;
        }
        set;
    }
    
    private Boolean isExecuting;
    private List<StripePaymentMehods.CreditCard> creditCards;
    private Map<String, String> couponDetails;

	public Handler_User(Boolean isExecuting) {
        this.isExecuting = isExecuting;
        this.creditCards = new List<StripePaymentMehods.CreditCard>();
        this.couponDetails = new Map<String, String>();
		if (processedIds == null) {
			processedIds = new Set<Id>();
		}
	}

	public void onBeforeInsert(List<User> triggerNew) {
        for (User user : triggerNew) {
            generateDiscountCode(user);
        }
        if (!this.couponDetails.isEmpty()) {
            System.enqueueJob(new CouponCreator(this.couponDetails));
        }
	}

	public void onBeforeUpdate(List<User> triggerOld , List<User> triggerNew, Map<Id, User> triggerOldMap , Map<Id, User> triggerNewMap) {
        if (mustBeExecuted(triggerNewMap.keySet())) {}
        for (User user : triggerNew) {
            generateDiscountCode(user);
        }
        if (!this.couponDetails.isEmpty()) {
            System.enqueueJob(new CouponCreator(this.couponDetails));
        }
    }

    public void onBeforeDelete(List<User> triggerOld , Map<Id, User> triggerOldMap) {
    }

	public void onAfterInsert(List<User> triggerNew, Map<Id, User> triggerNewMap) {	
    	for (User user : triggerNew) {
            getNewCreditCards(user, null);
    	}
        pushCreditCards();
	}

	public void onAfterUpdate(List<User> triggerOld , List<User> triggerNew , Map<Id,User> triggerOldMap , Map<Id,User> triggerNewMap) {
        if (mustBeExecuted(triggerNewMap.keySet())) {
            for (User user : triggerNew) {
                getNewCreditCards(user, triggerOldMap.get(user.Id));
            }
            pushCreditCards();
        }
    }

    public void onAfterDelete(List<User> triggerOld , Map<Id, User> triggerOldMap) {
    }

    public void onAfterUndelete(List<User> triggerNew) {
    }

    private Boolean mustBeExecuted(Set<Id> ids){
        if (Trigger.isBefore) {
            if (processedIds.containsAll(ids)) {
                return false;
            } else {
                return true;  
            } 
        } else {
            if (!processedIds.containsAll(ids)) {
                processedIds.addAll(ids); 
                return true;  
            } else {
                return false; 
            }
        } 
    }

//##############################################################################################################################################################################################
//############################################################################ BUSINESS METHODS ################################################################################################
//##############################################################################################################################################################################################

    public static List<User> getUsersWithDiscountCodes() {
        return [SELECT DiscountCode__c FROM User WHERE DiscountCode__c != null];
    }

    private void generateDiscountCode(User newUser) {
        if (Test.isRunningTest()) {
            return;
        }

        String discountCode;
        while (String.isBlank(newUser.DiscountCode__c)) {
            discountCode = Randomizer.getRandomCode((Integer) discountSettings.DiscountCodeLength__c);
            if (discountCodes.add(discountCode)) {
                newUser.DiscountCode__c = discountCode;
                this.couponDetails.put(newUser.DiscountCode__c, composeCouponName(newUser));
            }
        }
    }

    private static String composeCouponName(User newUser) {
        String couponName = COUPON_NAME_PREFIX;
        if (String.isNotBlank(newUser.FirstName)) {
            couponName += newUser.FirstName + ' ';
        }
        couponName = couponName + newUser.LastName;
        if (couponName.length() > MAX_COUPON_NAME_LENGTH) {
            return couponName.substring(0, MAX_COUPON_NAME_LENGTH);
        }
        return couponName;
    }

    private void getNewCreditCards(User newVersion, User oldVersion) {
        if (hasChangedCreditCardNumber(newVersion, oldVersion) && hasAllCreditCardFieldsFilled(newVersion)) {
            this.creditCards.add(new StripePaymentMehods.CreditCard(newVersion));
        }
    }

    private Boolean hasAllCreditCardFieldsFilled(User user) {
        return String.isNotBlank(user.CreditCardNumber__c) &&  String.isNotBlank(user.ExpiryMonth__c) && 
                String.isNotBlank(user.ExpiryYear__c) &&  String.isNotBlank(user.CVC__c);
    }

    private Boolean hasChangedCreditCardNumber(User newVersion, User oldVersion) {
        return oldVersion == null || newVersion.CreditCardNumber__c != oldVersion.CreditCardNumber__c;
    }
    
    private void pushCreditCards() {
        if (isIntegrationEnabled() && !this.creditCards.isEmpty()) {
            System.enqueueJob(new PaymentMethodPushJob(this.creditCards));
        }
    }

    private Boolean isIntegrationEnabled() {
        return Stripe.globalSettings.IsIntegrationEnabled__c;
    }

    public class PaymentMethodPushJob implements Queueable, Database.AllowsCallouts {

        private List<StripePaymentMehods.CreditCard> creditCards;

        public PaymentMethodPushJob(List<StripePaymentMehods.CreditCard> creditCards) {
            this.creditCards = creditCards;
        }

        public void execute(QueueableContext queueableContext) {
            for (StripePaymentMehods.CreditCard creditCard : creditCards) {
                StripePaymentMehods.pushPaymentMethod(creditCard);
            }
        }
    }

    public class CouponCreator implements Queueable, Database.AllowsCallouts {

        private Map<String, String> couponDetails;

        public CouponCreator(Map<String, String> couponDetails) {
            this.couponDetails = couponDetails;
        }

        public void execute(QueueableContext queueableContext) {
            for (String couponCode : couponDetails.keySet()) {
                StripeCoupons connector = new StripeCoupons();
                if (!Test.isRunningTest()) {
                    connector.createCoupon(couponCode, couponDetails.get(couponCode));
                }
            }
        }
    }
}