@isTest
public class SocialSignPARegistrationHandler_Test {

    testmethod public static void testCanCreateUser() {
        UnitTestHelper.createDiscountSettings();
        SocialSignPAccountRegistrationHandler handler = new SocialSignPAccountRegistrationHandler();
        Auth.UserData data = createUser('test@example.com','John','Adams');
        
        System.Assert(handler.canCreateUser(data),'Handler should be able to create this user');
    }
  
    testmethod public static void testCanCreateUserNegative() {
        UnitTestHelper.createDiscountSettings();
        SocialSignPAccountRegistrationHandler handler = new SocialSignPAccountRegistrationHandler();
        Auth.UserData data = createUser(null,'Thomas','Jones-Drew');
        
        System.Assert(!handler.canCreateUser(data),'Handler should not be able to create user with missing email');
    }

    testmethod public static void testCreateInternalUser() {
        UnitTestHelper.createDiscountSettings();
        SocialSignPAccountRegistrationHandler handler = new SocialSignPAccountRegistrationHandler();
        
        Auth.UserData data = createUser('tjones@example.com','Thomas','Jones-Drew');
        
        
        Test.startTest();
        
        User theUser = handler.createUser(null, data);
        
        Test.stopTest();
        
        validate(theUser,data);
        
    }

    testMethod public static void testUpdateUser() {
        UnitTestHelper.createDiscountSettings();
        SocialSignPAccountRegistrationHandler handler = new SocialSignPAccountRegistrationHandler();
        
        Auth.UserData data = createUser('tjonesbb@example.com','Thomas','Jones-Drew');
        User theUser = handler.createUser(null, data);
        insert theUser;
        
        Test.startTest();
        
        validate(theUser,data);
        
        data.firstName='Tom';
        handler.updateUser(theUser.id, null, data);
        
        User theUpdatedUser = [SELECT Id,firstName,Email,LastName 
                                 from User 
                                Where Id = :theUser.id];
        
        validate(theUpdatedUser,data);
        
        Test.stopTest();

    }

    testmethod public static void testCreateCommunityUser() {
        UnitTestHelper.createDiscountSettings();
        SocialSignPAccountRegistrationHandler handler = new SocialSignPAccountRegistrationHandler();
        
        Auth.UserData data = createUser('tjones@example.com','Thomas','Jones-Drew');
                
        Test.startTest();
        String theCommunityId = '00000001';
        data.attributeMap.put('sfdc_networkid',theCommunityId);
        
        User theUser = handler.createUser(null, data);
        
        Test.stopTest();
        
        validate(theUser,data);
        
        // Additional validations for Community User
        System.Assert(theUser.ContactId!=null,'Contact must be set for user');
        
    }

    private static void validate(User theUser, Auth.UserData data) {
        System.Assert(theUser!=null,'User must not be null');
        System.AssertEquals(theUser.email,data.email,'Email address must be the same');
        System.AssertEquals(theUser.FirstName,data.FirstName,'First name must match');
        System.AssertEquals(theUser.LastName,data.LastName,'Last name must match');
    }


    private static Auth.UserData createUser(String email,String lastName, String firstName) {
         Map<String, String> attributeMap = new Map<String,String>();
         String identifier = lastName+System.currentTimeMillis();
         String locale = 'en_US';
         return new Auth.UserData( identifier,
               firstName,
               lastName,
              '', // fullname
               email,
               '', // link
               '', // userName
               locale,
               '', // provider
               '', // siteLoginUrl
               attributeMap);       
    }
}