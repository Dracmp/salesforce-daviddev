public without sharing class CommunityUserCreator implements Queueable, Database.AllowsCallouts {

    private static final String COMMUNITY_USER_PROFILE_ID = '00e0N000001RN7DQAW';
    private static final String COMMUNITY_USER_LANGUAGE = 'es';
    private static final String COMMUNITY_USER_EMAIL_ENCODING_KEY = 'ISO-8859-1';
    private static final String COMMUNITY_USER_TIMEZONE = 'Europe/Brussels';
    private static final String COMMUNITY_USER_LOCALE = 'es_ES';
    private static final Integer DEFAULT_ALIAS_LENGTH = 6;
    private static final Integer MAX_NICKNAME_LENGTH = 36;

    private Account account;
    private User communityUser;
    private Set<String> usernames;
    private Set<String> alias;
    private Set<String> nicknames;

    public CommunityUserCreator(Account account) {
        this.account = account;
        this.usernames = new Set<String>();
        this.alias = new Set<String>();
        this.nicknames = new Set<String>();
    }

    private void createCommunityUser() {
        retrieveUsedNames();
        createSalesforceRecord();
        setPaymentMethodFields();
        insert communityUser;
    }

    private void retrieveUsedNames() {
        for (User existingUser : getAllExistingUsers()) {
            this.usernames.add(existingUser.Username);
            this.alias.add(existingUser.Alias);
            this.nicknames.add(existingUser.CommunityNickname);
        }
    }

    private List<User> getAllExistingUsers() {
        return [SELECT Username, Alias, CommunityNickname FROM User];
    }

    private void createSalesforceRecord() {
        this.communityUser = new User(
            FirstName = account.FirstName,
            LastName = account.LastName,
            Phone = account.Phone, 
            ContactId = account.PersonContactId,
            UserName =  generateUniqueName(account.PersonEmail, this.usernames),
            Email = account.PersonEmail,
            Alias = generateUniqueName(Randomizer.getRandomCode(DEFAULT_ALIAS_LENGTH), this.alias),
            TimeZoneSidKey = COMMUNITY_USER_TIMEZONE,
            LocaleSidKey = COMMUNITY_USER_LOCALE,
            EmailEncodingKey = COMMUNITY_USER_EMAIL_ENCODING_KEY,
            LanguageLocaleKey = COMMUNITY_USER_LANGUAGE,
            ProfileId  = COMMUNITY_USER_PROFILE_ID,
            CommunityNickname = generateUniqueName(createNickname(), this.usernames)
        );
    }

    private String generateUniqueName(String name, Set<String> usedNames) {
        Integer index = 0;
        while (!usedNames.add(name)) {
            name = name + ++index;
        }
        return name;
    }

    private String createNickname() {
        String nickname = account.LastName;
        if (String.isNotBlank(account.FirstName)) {
            nickname = account.FirstName + '.' + nickname;
        }
        if (nickname.length() > MAX_NICKNAME_LENGTH) {
            nickname = nickname.substring(0 , MAX_NICKNAME_LENGTH);
        }
        return nickname;
    }
    
    private void setPaymentMethodFields() {
        StripePaymentMehods connector = new StripePaymentMehods();
        List<StripePaymentMehods.CreditCard> cards = connector.getCustomerPaymentMethods(this.account.StripeId__pc);
        if (!cards.isEmpty()) {
            communityUser.CreditCardNumber__c = cards[0].cardNumber;
            communityUser.CardHolderName__c	 = cards[0].cardHolderName;
            communityUser.ExpiryYear__c = cards[0].expiryYear;
            communityUser.ExpiryMonth__c = cards[0].expiryMonth;
            communityUser.CVC__c = cards[0].cvc;
        }
    }

    public void execute(QueueableContext queueableContext) {
        createCommunityUser();
    }
}