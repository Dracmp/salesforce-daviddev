@isTest
private class UserProfileHeaderControllerTest {
    @isTest static void createHandoutCreatorCertificateCMH3() {
        UnitTestHelper.createDiscountSettings();

        Id profileId = [SELECT Id FROM Profile WHERE Name='Campmany Premium User'].Id;
        List<RecordType> rt = [SELECT Id FROM RecordType WHERE sObjectType = 'Account' AND isActive = true AND isPersonType = true];

        Account account = new Account(FirstName ='Test', LastName = 'Surname', RecordTypeId = rt[0].Id, BuyerPersona__pc='persona_1', StripeId__pc='123');
        insert account;

        account = [SELECT Id, PersonContactId FROM Account WHERE Id =: account.Id];

        User user = new User(
            alias = 'test123', 
            email='test123@noemail.com',
            emailencodingkey='UTF-8', 
            lastname='Test', 
            languagelocalekey='en_US',
            localesidkey='en_US', 
            profileId = profileId, 
            country='United States',
            IsActive =true,
            ContactId = account.PersonContactId,
            timezonesidkey='America/Los_Angeles',
            username='tester@noemail.com'
        );
       
        insert user;
        system.runAs(user) {
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new StripeMockCallout());

            UserProfileHeaderController.getActiveSubscription();
            Test.stopTest();
        }

    }

    public class StripeMockCallout implements HttpCalloutMock{
        public HttpResponse respond(HTTPRequest req){
            HttpResponse res = new HttpResponse();
            res.setStatus('OK');
            res.setStatusCode(200);
            res.setBody('{ "has_more" : false, "data" : [{"id" : "123", "status" :  "active", "plan" : { "id" : "plan1", "amount" : 10, "active" : true, "product" : "PlanPlus"}}]}');
            return res;
        }
    }
}