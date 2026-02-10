@RestResource(urlMapping='/Zapier/*')
global without sharing class ZapierApiService {
    // action when the checkout session is completed
    @HttpPost
    global static String doPost(StripeEvent event) {
        if (String.isBlank(event.type)) {
            return null;
        }

        switch on event.type {
            when 'invoice.paid' {
                return handleInvoice(event);
            }
            when 'charge.refunded' {
                handleRefund(event);
                return null;
            }
        }

        return null;
    }

    // action when a subscription is cancelled
    @HttpPatch
    global static String doPatch(Subscription cs) {
        if (String.isBlank(cs.subscription) || String.isBlank(cs.customer)) {
            return null;
        }

        List<StripeSubscription__c> subscriptions = new List<StripeSubscription__c>(
            [SELECT Id FROM StripeSubscription__c WHERE StripeId__c = :cs.subscription]
        );

        List<Account> accounts = new List<Account>([SELECT Id FROM Account WHERE StripeId__pc = :cs.customer]);

        List<StripeSubscription__c> activeSubscriptions = new List<StripeSubscription__c>(
            [
                SELECT Id
                FROM StripeSubscription__c
                WHERE
                    StripeId__c != :cs.subscription
                    AND AccountId__r.StripeId__pc = :cs.customer
                    AND Status__c = 'Activo'
            ]
        );

        if (subscriptions.isEmpty() && activeSubscriptions.isEmpty()) {
            if (!accounts.isEmpty()) {
                accounts[0].CampmanyPremiumUser__pc = 'Inactive';
                accounts[0].OnboardingComplete__pc = false;
                update accounts[0];
            }
            return cs.customer;
        }

        for (StripeSubscription__c s : subscriptions) {
            s.EndDate__c = System.today();
        }

        update subscriptions;

        if (activeSubscriptions.isEmpty()) {
            if (!accounts.isEmpty()) {
                accounts[0].CampmanyPremiumUser__pc = 'Inactive';
                accounts[0].OnboardingComplete__pc = false;
                update accounts[0];
            }
            return cs.customer;
        }

        return null;
    }

    // action to activate/desactivate users
    @HttpPut
    global static void doPut(UserAction ua) {
        switch on ua.action {
            when 'enable' {
                activateUsers(ua.client_reference_id);
            }
            when 'disable' {
                deactivateUsers(ua.customer);
            }
            when else {
                return;
            }
        }
    }

    public static void activateUsers(Id accountId) {
        List<Account> accounts = new List<Account>(
            [
                SELECT Id, PersonContactId, PersonEmail, FirstName, LastName, PremiumId__pr.Alias
                FROM Account
                WHERE Id = :accountId
            ]
        );

        if (accounts.isEmpty()) {
            return;
        }

        List<Profile> premiumProfile = new List<Profile>(
            [
                SELECT Id, Name, UserLicense.Name
                FROM Profile
                WHERE UserLicense.Name = 'Customer Community' AND Name = 'Campmany Premium User'
            ]
        );

        if (premiumProfile.isEmpty()) {
            return;
        }

        List<User> premiumUser = new List<User>(
            [
                SELECT Id, IsActive
                FROM User
                WHERE Username = :accounts[0].PersonEmail AND ProfileId = :premiumProfile[0].Id
            ]
        );

        List<PermissionSet> ps = new List<PermissionSet>([SELECT Id FROM PermissionSet WHERE Name = 'S3_Link_User']);

        if (premiumUser.isEmpty()) {
            String alias = accounts[0].FirstName + accounts[0].LastName;
            alias = alias.substring(0, Math.min(8, alias.length())).toLowerCase();

            User u = new User(
                Username = accounts[0].PersonEmail,
                FirstName = accounts[0].FirstName,
                LastName = accounts[0].LastName,
                Alias = alias,
                Email = accounts[0].PersonEmail,
                ContactId = accounts[0].PersonContactId,
                ProfileId = premiumProfile[0].Id,
                EmailEncodingKey = 'UTF-8',
                TimeZoneSidKey = 'Europe/Madrid',
                LocaleSidKey = 'es_ES',
                LanguageLocaleKey = 'es',
                NEILON__Is_S3_Link_User__c = true,
                IsActive = true
            );

            insert u;

            if (!ps.isEmpty()) {
                PermissionSetAssignment psa = new PermissionSetAssignment();
                psa.AssigneeId = u.Id;
                psa.PermissionSetId = ps[0].Id;

                insert psa;
            }

            return;
        }

        if (!premiumUser[0].IsActive) {
            update new User(
                Id = premiumUser[0].Id,
                IsActive = true,
                FirstName = accounts[0].FirstName,
                LastName = accounts[0].LastName,
                Alias = (accounts[0].FirstName + accounts[0].LastName).substring(0, 8).toLowerCase(),
                NEILON__Is_S3_Link_User__c = true
            );

            if (!ps.isEmpty()) {
                List<PermissionSetAssignment> assigments = new List<PermissionSetAssignment>(
                    [
                        SELECT Id
                        FROM PermissionSetAssignment
                        WHERE AssigneeId = :premiumUser[0].Id AND PermissionSetId = :ps[0].Id
                    ]
                );

                if (assigments.isEmpty()) {
                    PermissionSetAssignment psa = new PermissionSetAssignment();
                    psa.AssigneeId = premiumUser[0].Id;
                    psa.PermissionSetId = ps[0].Id;

                    insert psa;
                }
            }
        }
    }

    private static String handleInvoice(StripeEvent event) {
        if (String.isBlank(event.opportunity_id)) {
            return null;
        }

        List<Opportunity> opportunities = new List<Opportunity>(
            [
                SELECT
                    Id,
                    IsClosed,
                    OwnerId,
                    AccountId,
                    Account.PersonContactId,
                    Account.PersonEmail,
                    Account.FirstName,
                    Account.LastName,
                    Account.Province__pc,
                    (
                        SELECT Id
                        FROM OpportunityLineItems
                        ORDER BY CreatedDate DESC
                    )
                FROM Opportunity
                WHERE Id = :event.opportunity_id AND AccountId != NULL
            ]
        );

        if (opportunities.isEmpty()) {
            return null;
        }

        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{
                Account.SObjectType,
                Opportunity.SObjectType,
                OpportunityLineItem.SObjectType,
                RevisoPedido__c.SObjectType,
                StripeSubscription__c.SObjectType
            }
        );

        RevisoPedido__c p = new RevisoPedido__c(
            Name = 'Pedido Premium ' + System.now().format('yyyy-MM-dd') + ' ' + opportunities[0].Account.LastName,
            Departamento__c = AccountService.getDepartment(opportunities[0].Account.Province__pc),
            Clase_Servicio__c = 'Premium',
            SituacionPago__c = 'Cobrado',
            // divide by 121 to exclude IVA and convert from cents to euros
            Precio__c = event.amount_total / 121,
            Asesor__c = opportunities[0].OwnerId,
            OwnerId = opportunities[0].OwnerId,
            PersonAccount__c = opportunities[0].Account.PersonContactId,
            Fecha_pedido__c = System.today(),
            Oportunidad__c = opportunities[0].Id,
            StripeChargeId__c = event.charge
        );

        // first payment
        if (!opportunities[0].IsClosed) {
            Account a = new Account(
                Id = opportunities[0].AccountId,
                StripeId__pc = event.customer,
                LifecycleStageHubspot__pc = 'customer',
                CampmanyPremiumUser__pc = 'Active',
                CRM2MC__pc = true,
                CRMtoMC__c = true
            );
            uow.registerDirty(a);

            Opportunity o = new Opportunity(
                Id = opportunities[0].Id,
                CloseDate = System.today(),
                StageName = 'Closed Won'
            );
            uow.registerDirty(o);

            if (!opportunities[0].OpportunityLineItems.isEmpty()) {
                OpportunityLineItem i = new OpportunityLineItem(
                    UnitPrice = event.amount_total / 100,
                    Id = opportunities[0].OpportunityLineItems[0].Id
                );
                uow.registerDirty(i);
            }

            uow.registerNew(
                new StripeSubscription__c(
                    AccountId__c = opportunities[0].AccountId,
                    StartDate__c = System.today(),
                    StripeId__c = event.subscription,
                    OpportunityId__c = opportunities[0].Id
                )
            );

            uow.registerNew(p);
            uow.commitWork();

            return opportunities[0].AccountId;
        }

        if (String.isBlank(event.price_id)) {
            return null;
        }

        uow.registerNew(p);

        List<PricebookEntry> entries = new List<PricebookEntry>(
            [
                SELECT Id, StripePriceId__c
                FROM PricebookEntry
                WHERE StripePriceId__c = :event.price_id
            ]
        );

        if (entries.isEmpty()) {
            return null;
        }

        // remaining payments
        OpportunityLineItem i = new OpportunityLineItem(
            Quantity = 1,
            TotalPrice = event.amount_total / 100,
            PricebookEntryId = entries[0].Id,
            OpportunityId = event.opportunity_id
        );
        uow.registerNew(i);

        uow.commitWork();
        return null;
    }

    private static void handleRefund(StripeEvent event) {
        if (String.isBlank(event.charge)) {
            return;
        }

        List<RevisoPedido__c> orders = new List<RevisoPedido__c>(
            [
                SELECT Id
                FROM RevisoPedido__c
                WHERE StripeChargeId__c = :event.charge
            ]
        );

        if (orders.isEmpty()) {
            return;
        }

        orders[0].SituacionPago__c = 'Devuelto';

        update orders[0];

        return;
    }

    public static void deactivateUsers(String stripeCustomerId) {
        if (String.isBlank(stripeCustomerId)) {
            return;
        }

        List<User> users = new List<User>(
            [SELECT Id FROM User WHERE Account.StripeId__pc = :stripeCustomerId AND IsActive = TRUE]
        );

        if (users.isEmpty()) {
            return;
        }

        for (User u : users) {
            u.IsActive = false;
            u.NEILON__Is_S3_Link_User__c = false;
        }

        update users;
    }

    global class StripeEvent {
        global String type;
        global String customer;
        global String subscription;
        global String price_id;
        global String charge;
        global Decimal amount_total;
        global Id opportunity_id;
    }

    global class Subscription {
        global String customer;
        global String subscription;
    }

    global class UserAction {
        global String client_reference_id;
        global String customer;
        global String action;
    }
}