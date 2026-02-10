public without sharing class UserSelector extends fflib_SObjectSelector{
    public Schema.SObjectType getSObjectType(){
        return User.sObjectType;
     }

     public List<Schema.SObjectField> getSObjectFieldList(){
        return new List<Schema.SObjectField> {
            User.Id, 
            User.Username,
            User.Name,
            User.Email,
            User.Signature,
            User.CompanyName,
            User.Alias,
            User.CommunityNickname,
            User.ManagerId,
            User.IsActive,
            User.UserType,
            User.ProfileId,
            User.ContactId,
            User.NEILON__Is_S3_Link_User__c,
            User.Working_on_Valoration__c,
            User.Working_on_Lead__c
        };
    }

    public List<User> selectById(Set<Id> recordIds){
        return (List<User>) selectSObjectsById(recordIds);
     }

     public List<User> selectByProfileName(String profileName){
        fflib_QueryFactory query = newQueryFactory();
        query.setCondition('Profile.Name = :profileName');
        return (List<User>) Database.query( query.toSOQL());
     }

    public List<User> selectByEmail(String email){
        fflib_QueryFactory query = newQueryFactory();
        query.setCondition('Email = :email');
        return (List<User>) Database.query(query.toSOQL());
    }

    public List<User> selectByAlias(String alias){
        fflib_QueryFactory query = newQueryFactory();
        query.setCondition('Alias = :alias');
        return (List<User>) Database.query( query.toSOQL());
     }

    public List<User> selectByDivisionName(String divisionName){
        fflib_QueryFactory query = newQueryFactory();
        query.setCondition('Division = :divisionName');
        return (List<User>) Database.query( query.toSOQL());
     }

     public List<User> selectByContactId(Set<Id> contactIds){
        return (List<User>) Database.query(
            newQueryFactory()
            .setCondition('ContactId  IN :contactIds')
            .toSOQL());
    }

    public List<User> selectByUsername(String userName){
        return (List<User>) Database.query(
            newQueryFactory()
            .setCondition('UserName  = :userName')
            .toSOQL());
    }

     public List<User> selectByCommunityNickname(String nickName){
        return (List<User>) Database.query(
            newQueryFactory()
            .setCondition('CommunityNickname  = :nickName')
            .toSOQL());
    }
    

}