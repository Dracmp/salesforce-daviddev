@IsTest
private class ArticleCommentServiceTest {

    @TestSetup
    static void setup() {
        Knowledge__kav article = new Knowledge__kav(
            Title = 'Test Article',
            UrlName = 'test-article-url'
        );
        insert article;

        Article_Comment__c comment = new Article_Comment__c(Knowledge_Parent__c = article.Id, Body__c = 'Test Comment');
        insert comment;

        Article_Comment__c childComment = new Article_Comment__c(Knowledge_Parent__c = article.Id, Body__c = 'Test Child Comment', Parent_Comment__c = comment.Id);
        insert childComment;
    }

    @IsTest
    static void testCreateComment() {

        Id articleParentId = [SELECT Id FROM Knowledge__kav WHERE Title = 'Test Article' LIMIT 1].Id;
        String comment = 'This is a test comment';
        String articleUrl = '/articles/test-article-url'; 


        Test.startTest();
        new ArticleCommentService.ArticleCommentServiceImpl().createComment(articleParentId, comment, articleUrl);
        Test.stopTest();

        Article_Comment__c createdComment = [SELECT Id, Body__c FROM Article_Comment__c WHERE Knowledge_Parent__c = :articleParentId AND Body__c = :comment LIMIT 1];
        System.assertNotEquals(null, createdComment);
        System.assertEquals(comment, createdComment.Body__c);
    }

    @IsTest
    static void testCreateCommentResponse() {
        
        Id articleParentId = [SELECT Id FROM Knowledge__kav WHERE Title='Test Article' LIMIT 1].Id;
        Id commentParentId = [SELECT Id FROM Article_Comment__c WHERE Body__c='Test Comment' LIMIT 1].Id;
        String response = 'This is a test response';
        String articleUrl = 'http://example.com/article';
        Id notificationReceiverId = UserInfo.getUserId(); 

        Test.startTest();
        new ArticleCommentService.ArticleCommentServiceImpl().createCommentResponse(articleParentId, commentParentId, response, articleUrl, notificationReceiverId);
        Test.stopTest();

        Article_Comment__c createdResponse = [SELECT Id, Body__c FROM Article_Comment__c WHERE Knowledge_Parent__c = :articleParentId AND Parent_Comment__c = :commentParentId AND Body__c = :response LIMIT 1];
        System.assertNotEquals(null, createdResponse);
        System.assertEquals(response, createdResponse.Body__c);
    }

    @IsTest
    static void testDeleteComment() {
        
        Id commentId = [SELECT Id FROM Article_Comment__c WHERE Body__c='Test Comment' LIMIT 1].Id;

        Test.startTest();
        new ArticleCommentService.ArticleCommentServiceImpl().deleteComment(commentId);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM Article_Comment__c WHERE Id = :commentId];
        System.assertEquals(0, count);
    }

    @IsTest
    static void testGetArticleCommentByParent() {
        
        Id articleParentId = [SELECT Id FROM Knowledge__kav WHERE Title='Test Article' LIMIT 1].Id;

        Test.startTest();
        Map<Id, Article_Comment__c> commentsMap = new ArticleCommentService.ArticleCommentServiceImpl().getArticleCommentByParent(articleParentId);
        Test.stopTest();

        System.assertNotEquals(null, commentsMap);
        System.assertEquals(2, commentsMap.size()); 
    }
}