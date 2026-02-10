public without sharing class StripeUserJob implements Queueable {
    
    private static AccountSelector accountSelector = new AccountSelector();
    private static UserSelector userSelector = new UserSelector();
    
    private static final String PREMIUM_PROFILE_NAME   = 'Campmany Premium User';
    private static final String PREMIUM_LICENSE_NAME   = 'Customer Community';
    private static final String REQUIRED_PERMSET_NAME  = 'S3_Link_User';
    
    
    private Id accountId;
    private Boolean shouldActivate;
    
    public StripeUserJob(Id accountId, Boolean shouldActivate) {
        this.accountId     = accountId;
        this.shouldActivate = shouldActivate;
    }
    
    
    public static Id enqueueEnableAccess(Id accountId)  { return System.enqueueJob(new StripeUserJob(accountId, true)); }
    public static Id enqueueDisableAccess(Id accountId) { return System.enqueueJob(new StripeUserJob(accountId, false)); }
    
    
    private static Profile       cachedPremiumProfile;
    private static PermissionSet cachedRequiredPs;
    
    public void execute(QueueableContext qc) {
        Id jobId = (qc == null) ? null : qc.getJobId();

        Map<String, Object> ctx = new Map<String, Object>();
        ctx.put('accountId', accountId);
        ctx.put('shouldActivate', shouldActivate);

        try {
            List<Account> accs = accountSelector.selectById(new Set<Id>{ accountId });
            if (accs.isEmpty()) {
                reportError('account_lookup', new AuraHandledException('Cuenta no encontrada'), ctx, jobId);
                return;
            }
            Account acc = accs[0];
            ctx.put('contactId', acc.PersonContactId);

            if (acc == null || acc.PersonContactId == null || String.isBlank(acc.PersonEmail)) {
                reportError('account_missing_contact', new AuraHandledException('Persona sin ContactId o email'), ctx, jobId);
                return;
            }

            Profile premiumProfile = getPremiumProfile();
            if (premiumProfile == null) {
                throw new AuraHandledException(
                    'Perfil "' + PREMIUM_PROFILE_NAME + '" (' + PREMIUM_LICENSE_NAME + ') no encontrado.'
                    );
            }
            PermissionSet ps = getRequiredPermissionSet();

            String desiredUsername = buildUsername(acc.PersonEmail);
            String aliasNick = buildAlias(acc.FirstName, acc.LastName);

            List<User> existing = userSelector.selectByContactId(new Set<Id> {acc.PersonContactId});

            if (existing.isEmpty()) {
                List<User> byUsername = userSelector.selectByUsername(desiredUsername);
                List<User> byNickname = userSelector.selectByCommunityNickname(aliasNick);
                if (!byNickname.isEmpty() && byNickname[0].ContactId != acc.PersonContactId) {
                    aliasNick = buildAlias(acc.FirstName, acc.LastName); 
                }
                if (!byUsername.isEmpty()) {
                    if (byUsername[0].ContactId != acc.PersonContactId) {
                        desiredUsername = buildAltUsername(acc.PersonEmail, acc.Id);
                    } else {
                        existing = byUsername;
                    }
                }
            }

            if (shouldActivate) {
                activateUser(existing, acc, premiumProfile, ps, desiredUsername, aliasNick);
            } else {
                deactivateUser(existing, ps);
            }

        } catch (DmlException e) {
            reportError('dml_error', e, ctx, jobId);
            throw e;
        } catch (Exception e) {
            reportError('execution_error', e, ctx, jobId);
            throw e;
        }
    }
    
    
    private void activateUser(List<User> existing, Account acc, Profile premiumProfile, PermissionSet ps, String username, String aliasNick) {
        
        if (!existing.isEmpty()) {
            fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ User.SObjectType }
            );
            User u = existing[0];
            Boolean needsUpdate = false;
            
            if (!u.IsActive) { u.IsActive = true; needsUpdate = true; }
            if (u.ProfileId != premiumProfile.Id) { u.ProfileId = premiumProfile.Id; needsUpdate = true; }
            if (u.NEILON__Is_S3_Link_User__c != true) { u.NEILON__Is_S3_Link_User__c = true; needsUpdate = true; }
            if (String.isBlank(u.Email) && !String.isBlank(acc.PersonEmail)) { u.Email = acc.PersonEmail; needsUpdate = true; }
            
            if (needsUpdate) uow.registerDirty(u);
            uow.commitWork();
            
            ensurePermsetAssigned(u.Id, ps.Id);
            return;
        }
        
        User newU = new User(
        Username              = username,
        Email                 = acc.PersonEmail,
        FirstName             = acc.FirstName,
        LastName              = acc.LastName,
        Alias                 = aliasNick,
        CommunityNickname     = aliasNick,
        ContactId             = acc.PersonContactId,
        ProfileId             = premiumProfile.Id,
        EmailEncodingKey      = 'UTF-8',
        TimeZoneSidKey        = 'Europe/Madrid',
        LocaleSidKey          = 'es_ES',
        LanguageLocaleKey     = 'es',
        NEILON__Is_S3_Link_User__c = true,
        IsActive              = true
            );
        
        try {
            fflib_SObjectUnitOfWork uowCreate = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ User.SObjectType }
            );
            uowCreate.registerNew(newU);
            uowCreate.commitWork();
        } catch (Exception firstTryEx) {
            newU.Username = buildAltUsername(acc.PersonEmail, acc.Id);
            fflib_SObjectUnitOfWork uowRetry = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ User.SObjectType }
            );
            uowRetry.registerNew(newU);
            uowRetry.commitWork();
        }

        ensurePermsetAssigned(newU.Id, ps.Id);
    }
    
    private void deactivateUser(List<User> existing, PermissionSet ps) {
        if (existing.isEmpty()) return;
        
        User u = existing[0];
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
        new List<Schema.SObjectType>{ User.SObjectType }
        );
        
        Boolean needsUpdate = false;
        if (u.IsActive) { u.IsActive = false; needsUpdate = true; }
        if (u.NEILON__Is_S3_Link_User__c == true) { u.NEILON__Is_S3_Link_User__c = false; needsUpdate = true; }
        if (needsUpdate) {
            uow.registerDirty(u);
            uow.commitWork();
        }
        
        
        List<PermissionSetAssignment> asg = [
                SELECT Id FROM PermissionSetAssignment
                WHERE  AssigneeId = :u.Id AND PermissionSetId = :ps.Id
            ];
        if (!asg.isEmpty()) {
            delete asg;
        }
        
    }

    private static Profile getPremiumProfile() {
        if (cachedPremiumProfile != null) return cachedPremiumProfile;
        List<Profile> prof = [
            SELECT Id, Name, UserLicenseId,
                   UserLicense.Name
            FROM   Profile
            WHERE  Name = :PREMIUM_PROFILE_NAME
            AND    UserLicense.Name = :PREMIUM_LICENSE_NAME
            LIMIT  1
        ];
        cachedPremiumProfile = prof.isEmpty() ? null : prof[0];
        return cachedPremiumProfile;
    }
    
    private static PermissionSet getRequiredPermissionSet() {
        if (cachedRequiredPs != null) return cachedRequiredPs;
        List<PermissionSet> psl = [
            SELECT Id, Name
            FROM   PermissionSet
            WHERE  Name = :REQUIRED_PERMSET_NAME
            LIMIT  1
        ];
        if (psl.isEmpty()) {
            throw new AuraHandledException(
                'Permission Set obligatorio "' + REQUIRED_PERMSET_NAME + '" no encontrado.'
                );
        }
        cachedRequiredPs = psl[0];
        return cachedRequiredPs;
    }
    
    private static void ensurePermsetAssigned(Id userId, Id permSetId) {
        List<PermissionSetAssignment> asg = [
            SELECT Id FROM PermissionSetAssignment
            WHERE  AssigneeId = :userId
            AND    PermissionSetId = :permSetId
            LIMIT  1
        ];
        if (asg.isEmpty()) {
            insert new PermissionSetAssignment(AssigneeId = userId, PermissionSetId = permSetId);
        }
    }
    
    private static String buildUsername(String email) {
        if (String.isBlank(email)) return null; 
        if (email.length() <= 80) return email;
    
        Integer at = email.indexOf('@');
        if (at < 1) return email.substring(0, 80); 
    
        String domain  = email.substring(at); 
        Integer maxLoc = Math.max(1, 80 - domain.length());
        return email.substring(0, Math.min(maxLoc, at)) + domain;
    }

    
    private static String buildAltUsername(String email, Id accountId) {

        Integer at = email.indexOf('@');
        if (at < 1) return buildUsername(email);
    
        String orgTag = UserInfo.getOrganizationId().substring(0, 5);
        String accTag = (accountId == null) ? 'acct' : String.valueOf(accountId).substring(0, 5);
    
        String local  = email.substring(0, at);
        String domain = email.substring(at); 
    
        String candidate = local + '+campmany.' + orgTag + '.' + accTag + domain;
        if (candidate.length() <= 80) return candidate;
    
        Integer maxLocal = Math.max(1, 80 - domain.length());
        String shortLocal = (local + '+cm.' + orgTag + '.' + accTag);
        if (shortLocal.length() > maxLocal) shortLocal = shortLocal.substring(0, maxLocal);
        return shortLocal + domain;
    }
    
    
    private static String buildAlias(String firstName, String lastName) {
        String base = (String.isBlank(firstName) ? '' : firstName) + (String.isBlank(lastName) ? '' : lastName);
        base = base.replaceAll('[^A-Za-z0-9]', '');
        if (String.isBlank(base)) base = 'user';
        Integer len = Math.min(8, base.length());
        return base.substring(0, len).toLowerCase();
    }

    private void reportError(String step, Exception e, Map<String, Object> ctx, Id jobId) {
        if (ctx == null) ctx = new Map<String, Object>();
        ctx.put('queueableId', jobId);
        StripeIntegrationError.report('StripeUserJob.' + step, e, ctx, true);
    }
}