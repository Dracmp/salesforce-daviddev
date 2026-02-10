public without sharing class AccountSelector extends fflib_SObjectSelector{
    public Schema.SObjectType getSObjectType(){
        return Account.sObjectType;
    }
    
    
    public List<Schema.SObjectField> getSObjectFieldList(){
        return new List<Schema.SObjectField> {
            Account.Name,
            Account.FirstName,
            Account.LastName,
            Account.Id,
            Account.PersonEmail,
            Account.Phone,
            Account.DNI__pc,
            Account.PersonContactId,
            Account.CreatedDate,
            Account.Province__pc,
            Account.StripeId__pc,
            Account.CampmanyPremiumUser__pc,
            Account.LifecycleStageHubspot__pc,
            Account.CRM2MC__pc,
            Account.CRMtoMC__c,
            Account.OnboardingComplete__pc,
            Account.OwnerId
        };
    }
    
    public List<Account> selectById(Set<Id> idSet){
        return (List<Account>) selectSObjectsById(idSet);
    }

    public List<Account> selectByIdGuestUser(Set<Id> idSet){
        return (List<Account>) Database.query( newQueryFactory().setCondition('Id in :idSet').toSOQL() );
    }

    private static String buildIdInClause(Set<Id> ids) {
        List<String> quotedIds = new List<String>();
        for (Id recordId : ids) {
            quotedIds.add('\'' + String.valueOf(recordId) + '\'');
        }
        return '(' + String.join(quotedIds, ',') + ')';
    }

   public List<Account> selectByEmail(Set<String> emailSet){
        Set<String> emailSetLower = new Set<String>();
        for(String email : emailSet) {
            emailSetLower.add(email.toLowerCase());
        }
        return (List<Account>) Database.query(
            newQueryFactory().setCondition('PersonEmail IN :emailSetLower').
            toSOQL()
            );
    }

     public List<Account> selectByDni(Set<String> dniSet){       
        return (List<Account>) Database.query(
            newQueryFactory().
                setCondition('DNI__pc IN :dniSet').
                toSOQL()
        );
    }
    
    public List<List<SObject>> selectByPhone(String phoneNumber) {
        return [FIND :phoneNumber IN PHONE FIELDS RETURNING Account(Id, Name, LastName, PersonEmail, Phone, CreatedDate)];
    }
    
    public List<Account> selectByPersonContactId(Set<Id> contactIds){
        return (List<Account>) Database.query(
            newQueryFactory()
            .setCondition('PersonContactId IN :contactIds')
            .toSOQL());
    }

    public List<Account> selectByStripeCustomerId(Set<String> stripeIds){
        return (List<Account>) Database.query(
            newQueryFactory()
            .setCondition('StripeId__pc IN :stripeIds')
            .toSOQL());
    }
    
}