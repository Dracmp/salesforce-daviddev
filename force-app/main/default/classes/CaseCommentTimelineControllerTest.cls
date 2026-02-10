@isTest
public class CaseCommentTimelineControllerTest {

    static testMethod void test_getComments_allPaths() {
        // ✅ Setup: internal user profile
        Profile userProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        // ✅ Person Account setup to get ContactID__c via formula
        RecordType paRt = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND IsPersonType = true LIMIT 1];

        Account acc = new Account(
            FirstName = 'Test',
            LastName = 'Customer',
            RecordTypeId = paRt.Id
        );
        insert acc;

        // ✅ Users
        User internalUser = new User(
            Alias = 'testu',
            Email = 'internal@example.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = userProfile.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'internalusertest@campmanyabogados.com',
            LastName = 'Internal'
        );
        insert internalUser;

        User customerUser = new User(
            Alias = 'custu',
            Email = 'customer@example.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = userProfile.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'customerusertest@campmanyabogados.com',
            ContactId = acc.PersonContactId,
            LastName = 'Internal'
        );
        insert customerUser;

        // ✅ Case
        Case c = new Case(Subject='Test Case', AccountId=acc.Id);
        insert c;

        // ✅ CaseComments
        List<CaseComment> comments = new List<CaseComment>{
            new CaseComment(ParentId=c.Id, CommentBody='Customer comment 1', CreatedById=customerUser.Id, CreatedDate=System.now().addMonths(-1)),
            new CaseComment(ParentId=c.Id, CommentBody='Customer comment 2 with keyword cliente', CreatedById=customerUser.Id, CreatedDate=System.now().addDays(-20)),
            new CaseComment(ParentId=c.Id, CommentBody='Internal comment 1', CreatedById=internalUser.Id, CreatedDate=System.now().addDays(-10)),
            new CaseComment(ParentId=c.Id, CommentBody='Internal comment 2', CreatedById=internalUser.Id, CreatedDate=System.now())
        };
        insert comments;

        Test.startTest();

        // ✅ Base call
        CaseCommentTimelineController.getComments(c.Id, 'all', 'DESC', 10, null, 0);

        // ✅ Filters
        CaseCommentTimelineController.getComments(c.Id, 'customer', 'DESC', 10, null, 0);
        CaseCommentTimelineController.getComments(c.Id, 'us', 'ASC', 10, null, 0);
        CaseCommentTimelineController.getComments(c.Id, 'thisMonth', 'DESC', 10, null, 0);
        CaseCommentTimelineController.getComments(c.Id, 'lastMonth', 'DESC', 10, null, 0);
        CaseCommentTimelineController.getComments(c.Id, 'last3Months', 'DESC', 10, null, 0);
        CaseCommentTimelineController.getComments(c.Id, 'lastYear', 'DESC', 10, null, 0);

        // ✅ Search
        CaseCommentTimelineController.getComments(c.Id, 'all', 'DESC', 10, 'cliente', 0); // match
        CaseCommentTimelineController.getComments(c.Id, 'all', 'DESC', 10, 'ab', 0);       // < 3 chars = ignored

        Test.stopTest();
    }

    static testMethod void test_getComments_missingRelations() {
        // Case with no AccountId
        Case cNoAcc = new Case(Subject='No Acc');
        insert cNoAcc;

        Test.startTest();
        CaseCommentTimelineController.getComments(
            cNoAcc.Id, 'customer', 'DESC', 5, null, 0
        );
        Test.stopTest();
    }

    static testMethod void test_getComments_accountNoPersonContact() {
        Account acc2 = new Account(Name='Standard Account'); // no PersonContactId
        insert acc2;

        Case c = new Case(Subject='No PersonContact', AccountId=acc2.Id);
        insert c;

        Test.startTest();
        CaseCommentTimelineController.getComments(
            c.Id, 'customer', 'DESC', 5, null, 0
        );
        Test.stopTest();
    }

    static testMethod void test_getComments_contactNoUser() {
        // Person Account with no associated User
        RecordType paRt = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND IsPersonType = true LIMIT 1];

        Account acc3 = new Account(
            FirstName='Lonely',
            LastName='Client',
            RecordTypeId=paRt.Id
        );
        insert acc3;

        Case c = new Case(Subject='No User for Contact', AccountId=acc3.Id);
        insert c;

        Test.startTest();
        CaseCommentTimelineController.getComments(
            c.Id, 'customer', 'DESC', 5, null, 0
        );
        Test.stopTest();
    }
}