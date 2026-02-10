public without sharing class ActivationUserJob implements Database.AllowsCallouts, Database.Batchable<Account> {

    private static final String CAMPMANY_USER_ACTIVE = 'Active';
    private static final String ACTIVATION_JOB_NAME = 'User Activation Job';
    private static final Integer TIME_TO_NEXT_BATCH = 5;
    private static final Integer DEFAULT_BATCH_SIZE = 1;
    private static final Integer RETRIES = 10;
    private static final Datetime DEFAULT_CREATION_DATE_TIMESTAMP = Datetime.newInstance(1970, 1, 1);

    private Boolean convertAllAccounts;

    public ActivationUserJob() {
        this(false);
    }

    public ActivationUserJob(Boolean convertAllAccounts) {
        this.convertAllAccounts = convertAllAccounts;
    }


    public List<Account> start(Database.BatchableContext context) {
        return [
            SELECT 
                Id, FirstName, LastName, Phone, PersonContactId, PersonEmail, StripeId__pc
            FROM
                Account
            WHERE 
                HasCommunityUser__pc = false
            AND
                StripeId__pc != null
            AND
                CampmanyPremiumUser__pc  = :CAMPMANY_USER_ACTIVE
            AND
                PersonContactId NOT IN (SELECT ContactId FROM User WHERE ContactId != null)
            AND
                LastModifiedDate >= :getCreationDateTimestamp()
        ];
    }

    private Datetime getCreationDateTimestamp() {
        if (this.convertAllAccounts) {
            return DEFAULT_CREATION_DATE_TIMESTAMP;
        }
        return System.now().addMinutes(-1 * TIME_TO_NEXT_BATCH * RETRIES);
    }

    public void execute(Database.BatchableContext context, List<Account> accounts) {
        for (Account account : accounts) {
            System.enqueueJob(new CommunityUserCreator(account));
        }
    }

    public void finish(Database.BatchableContext context) {
        System.scheduleBatch(
            new ActivationUserJob(),
            ACTIVATION_JOB_NAME,
            TIME_TO_NEXT_BATCH,
            DEFAULT_BATCH_SIZE
        );
    }
}