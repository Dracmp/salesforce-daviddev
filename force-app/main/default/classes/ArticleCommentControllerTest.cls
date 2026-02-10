@isTest
private class ArticleCommentControllerTest {

    static Article_Comment__c sampleComment;
    static Id parentId;

    @TestSetup
    static void setup() {
        Knowledge__kav article = new Knowledge__kav(
            Title = 'Test Article',
            UrlName = 'test-article-url'
        );
        insert article;

        sampleComment = new Article_Comment__c(
            Knowledge_Parent__c = article.Id,
            Body__c = 'Sample Comment'
        );
        insert sampleComment;
    }

    @isTest
    static void testGetCommentList() {
        Id articleParentId = [SELECT Id FROM Knowledge__kav WHERE Title = 'Test Article' LIMIT 1].Id;
        Test.startTest();
        Map<String, Object> result = ArticleCommentController.getCommentList(articleParentId);
        Test.stopTest();

        System.assert(result.containsKey('success') && (Boolean)result.get('success'), 'Expected success to be true');
        System.assert(result.containsKey('data'), 'Expected data to be present in the result');
        Map<Id, Article_Comment__c> comments = (Map<Id, Article_Comment__c>)result.get('data');
        System.assertNotEquals(null, comments, 'Expected data to be a map of comments');
        System.assertEquals(1, comments.size(), 'Expected one comment in the result');
    }

    @isTest
    static void testGetCommentListNoComments() {
    
        Test.startTest();
        Map<String, Object> result = ArticleCommentController.getCommentList(null);
        Test.stopTest();

        System.assert(result.containsKey('error'), 'Expected error to be present in the result');

    }

    @isTest
    static void testCreateComment() {
        Id articleParentId = [SELECT Id FROM Knowledge__kav WHERE Title = 'Test Article' LIMIT 1].Id;
        Test.startTest();
        Map<String, Object> result = ArticleCommentController.createComment(articleParentId, 'New Comment', 'http://example.com');
        Test.stopTest();

        System.assert(result.containsKey('success') && (Boolean)result.get('success'), 'Expected success to be true');
    }

    @isTest
    static void testDeleteComment() {
        Id sampleCommentId = [SELECT Id FROM Article_Comment__c WHERE Body__c = 'Sample Comment' LIMIT 1].Id;
        Test.startTest();
        Map<String, Object> result = ArticleCommentController.deleteComment(sampleCommentId);
        Test.stopTest();

        System.assert(result.containsKey('success') && (Boolean)result.get('success'), 'Expected success to be true');

        List<Article_Comment__c> remainingComments = [SELECT Id FROM Article_Comment__c WHERE Id = :sampleCommentId];
        System.assertEquals(0, remainingComments.size(), 'Expected no comments to remain');
    }

    @isTest
    static void testCreateCommentResponse() {
        Id sampleCommentId = [SELECT Id FROM Article_Comment__c WHERE Body__c = 'Sample Comment' LIMIT 1].Id;
        Id articleParentId = [SELECT Id FROM Knowledge__kav WHERE Title = 'Test Article' LIMIT 1].Id;

        Test.startTest();
        Map<String, Object> result = ArticleCommentController.createCommentResponse(
            articleParentId,
            sampleCommentId,
            'Response to sample comment',
            'http://example.com',
            null
        );
        Test.stopTest();

        System.assert(result.containsKey('success') && (Boolean)result.get('success'), 'Expected success to be true');
    }
}