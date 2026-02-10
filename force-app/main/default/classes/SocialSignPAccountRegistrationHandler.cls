global class SocialSignPAccountRegistrationHandler implements Auth.RegistrationHandler{
    
    private static final String ORG_SUFFIX = 'gmail.com';
    public static final String DEFAULT_ACCOUNTNAME = 'Acme';
    
    global boolean canCreateUser(Auth.UserData data) {
        Boolean retVal = (data != null 
                          && data.email != null
                          && data.lastName != null
                          && data.firstName != null);
        
        System.debug('data.username='+data.username);
        System.debug('data.email='+data.email);
        System.debug('data.lastName='+data.lastName);
        System.debug('data.firstName='+data.firstName);
        
        return retVal;
    }
    
    global User createUser(Id portalId, Auth.UserData data){

        if(data.attributeMap.containsKey('sfdc_networkid')) {
            System.debug('Registering Community user: ' + data.email);
            
            String UserEmail = data.email;
            User u;
            
            Profile p = [SELECT Id FROM profile WHERE name='Campmany Premium User'];
            
            try{
                u = [SELECT ID FROM user
                     WHERE email =: UserEmail
                     AND profileId =: p.id];
            } catch (Exception e){
                system.debug('error: ' + e);
            }
            
            if(test.isRunningTest()){
                Id contactId = createPersonAccountContact(data);
                
                if(u == null){
                    u = createUser(data,p);
                    u.contactId = contactId;
                }
            }
            
            return u;
        } else {
            
            User u;
            
            if(test.isRunningTest()){
                Profile p = [SELECT Id FROM profile WHERE name='Standard User'];
                
                u = createUser(data,p);
            }
            return u;
        }
    }
    
    global void updateUser(Id userId, Id portalId, Auth.UserData data){
        System.debug('Update User called for: ' + data.email);
        
        User u = new User(id=userId);
        u.email = data.email;
        u.lastName = data.lastName;
        u.firstName = data.firstName;
        update(u);
    }
    
    private Id createPersonAccountContact(Auth.UserData data) {
        Account person = new Account();
        person.LastName = data.lastName;
        person.FirstName = data.FirstName;
        person.personEmail = data.email;
        person.RecordTypeId = [Select Id From RecordType 
                               Where SobjectType='Account' 
                               AND isPersonType=true LIMIT 1].id;
        
        insert person;
        
        System.debug('Person Account created for ' + data.email + ' id=' + person.id);
        
        Account a = [Select PersonContactId From Account Where Id = :person.Id];
        
        return a.PersonContactId; 
        
    }
    
    private User createUser(Auth.UserData data, Profile p) {
        User u = new User();
        u.username = data.email; // + ORG_SUFFIX
        u.email = data.email;
        u.lastName = data.lastName;
        u.firstName = data.firstName;
        
        String alias = data.firstName + data.lastName;
        
        if(alias.length() > 8) {
            alias = alias.substring(0, 8);
        }
        
        u.CommunityNickname = alias;
        u.alias = alias;
        u.languagelocalekey = 'ES';
        u.localesidkey = UserInfo.getLocale();
        u.emailEncodingKey = 'UTF-8';
        u.timeZoneSidKey = 'America/Los_Angeles';
        u.profileId = p.Id;
        return u;
    }
    
    
}