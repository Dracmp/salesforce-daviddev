@IsTest
public class KnowledgeServiceTest {

    @IsTest
    static void testGetArticlesFirstSearch() {

        fflib_ApexMocks mocks = new fflib_ApexMocks();
        KnowledgeSelector selectorMock = (KnowledgeSelector) mocks.mock(KnowledgeSelector.class);

        List<Knowledge__kav> mockArticlesCourt = new List<Knowledge__kav>{
            new Knowledge__kav(Id = fflib_IdGenerator.generate(Knowledge__kav.sObjectType), Title = 'Court', UrlName = 'court1')
        };

        List<List<SObject>> mockSObjectCourt = new List<List<SObject>>{ (List<SObject>)mockArticlesCourt };

        List<knowledge__DataCategorySelection> mockCategories = new List<knowledge__DataCategorySelection>{
            new knowledge__DataCategorySelection(
                DataCategoryName = 'Court', 
                DataCategoryGroupName = 'Legal', 
                ParentId = mockArticlesCourt.get(0).Id)
        };

        mocks.startStubbing();
        mocks.when(selectorMock.getArticlesByCategoryGroup('Court')).thenReturn(mockSObjectCourt);
        mocks.when(selectorMock.getArticlesByCategoryGroup('Pathology')).thenReturn(new List<List<SObject>>());
        mocks.when(selectorMock.getDataCategories()).thenReturn(mockCategories);
        mocks.stopStubbing();

        KnowledgeService.IKnowledgeService service = new KnowledgeService.KnowledgeServiceImpl(selectorMock);

        Map<Id, Map<String, Object>> result = service.getArticlesFirstSearch('Legal', 'Court', 'Pathology');

        System.assertEquals(1, result.size());
    }
    
    
    @IsTest
    static void testGetArticlesByParam() {

        fflib_ApexMocks mocks = new fflib_ApexMocks();
        KnowledgeSelector selectorMock = (KnowledgeSelector) mocks.mock(KnowledgeSelector.class);

        List<Knowledge__kav> mockArticlesPathology = new List<Knowledge__kav>{
            new Knowledge__kav(Id = fflib_IdGenerator.generate(Knowledge__kav.sObjectType), Title = 'Pathology', UrlName = 'pathology1')
        };

        List<List<SObject>> mockSObjectPathology = new List<List<SObject>>{ (List<SObject>)mockArticlesPathology };

        List<knowledge__DataCategorySelection> mockCategories = new List<knowledge__DataCategorySelection>{
            new knowledge__DataCategorySelection(DataCategoryName = 'Pathology', DataCategoryGroupName = 'Legal', ParentId = mockArticlesPathology.get(0).Id)
        };

        mocks.startStubbing();
        mocks.when(selectorMock.getArticlesByCategoryGroup('Pathology')).thenReturn(mockSObjectPathology);
        mocks.when(selectorMock.getDataCategories()).thenReturn(mockCategories);
        mocks.stopStubbing();

        KnowledgeService.IKnowledgeService service = new KnowledgeService.KnowledgeServiceImpl(selectorMock);

        Map<Id, Map<String, Object>> result = service.getArticlesByParam('Legal', 'Pathology');

        System.assertEquals(1, result.size());

    }
    
    @IsTest
    static void testCreateArticleByTitle() {
        String title = 'Test Article Title';
        String consulta = 'This is a test consultation content';
        String solucion = 'This is a test solution content';

        KnowledgeService.IKnowledgeService service = new KnowledgeService.KnowledgeServiceImpl(new KnowledgeSelector());

        Test.startTest();
        Map<String, Object> result = service.createArticleByTitle(title, consulta, solucion);
        Test.stopTest();

        System.assertEquals(true, result.get('success'), 'Expected article creation to be successful');

        Knowledge__kav createdArticle = [SELECT Id, Title, UrlName, Details__c FROM Knowledge__kav WHERE Title = :title LIMIT 1];

        System.assertNotEquals(null, createdArticle, 'Expected the article to be found in the database');

    }
}