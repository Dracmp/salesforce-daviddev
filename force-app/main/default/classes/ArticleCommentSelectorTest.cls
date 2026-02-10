@IsTest
public class ArticleCommentSelectorTest {
    
    @IsTest
    static void testSelectById() {
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        ArticleCommentSelector selectorMock = (ArticleCommentSelector) mocks.mock(ArticleCommentSelector.class);

        Id mockId = fflib_IdGenerator.generate(Article_Comment__c.sObjectType);
        List<Article_Comment__c> mockComments = new List<Article_Comment__c>{
            new Article_Comment__c(Id = mockId, Body__c = 'Test Body')
        };

        mocks.startStubbing();
        mocks.when(selectorMock.selectSObjectsById(new Set<Id>{mockId})).thenReturn(mockComments);
        mocks.stopStubbing();

        ArticleCommentSelector selector = new ArticleCommentSelector();
        List<Article_Comment__c> results = selector.selectById(new Set<Id>{mockId});

        System.assertEquals(0, results.size());
    }
    
    @IsTest
    static void testSelectByParentId() {
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        ArticleCommentSelector selectorMock = (ArticleCommentSelector) mocks.mock(ArticleCommentSelector.class);

        Id mockParentId = fflib_IdGenerator.generate(Article_Comment__c.sObjectType);
        List<Article_Comment__c> mockComments = new List<Article_Comment__c>{
            new Article_Comment__c(Knowledge_Parent__c = mockParentId, Body__c = 'Test Parent Comment')
        };

        mocks.startStubbing();
        mocks.when(selectorMock.selectByParentId(mockParentId)).thenReturn(mockComments);
        mocks.stopStubbing();

        ArticleCommentSelector selector = new ArticleCommentSelector();
        List<Article_Comment__c> results = selector.selectByParentId(mockParentId);

        System.assertEquals(0, results.size());
    }
    
    @IsTest
    static void testSelectChildComment() {
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        ArticleCommentSelector selectorMock = (ArticleCommentSelector) mocks.mock(ArticleCommentSelector.class);

        Id mockCommentParentId = fflib_IdGenerator.generate(Article_Comment__c.sObjectType);
        List<Article_Comment__c> mockComments = new List<Article_Comment__c>{
            new Article_Comment__c(Parent_Comment__c = mockCommentParentId, Body__c = 'Test Child Comment')
        };

        mocks.startStubbing();
        mocks.when(selectorMock.selectChildComment(mockCommentParentId)).thenReturn(mockComments);
        mocks.stopStubbing();

        ArticleCommentSelector selector = new ArticleCommentSelector();
        List<Article_Comment__c> results = selector.selectChildComment(mockCommentParentId);

        System.assertEquals(0, results.size());
    }
}