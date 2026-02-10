@IsTest
public class BoardArticlesControllerTest {

    @IsTest
    static void testFirstFilteredArticlesSearch() {

        fflib_ApexMocks mocks = new fflib_ApexMocks();
        KnowledgeSelector selectorMock = (KnowledgeSelector) mocks.mock(KnowledgeSelector.class);

        List<Knowledge__kav> mockArticlesCourt = new List<Knowledge__kav>{
            new Knowledge__kav(Id = fflib_IdGenerator.generate(Knowledge__kav.sObjectType), Title = 'Court', UrlName = 'court1')
        };
        List<Knowledge__kav> mockArticlesPathology = new List<Knowledge__kav>{
            new Knowledge__kav(Id = fflib_IdGenerator.generate(Knowledge__kav.sObjectType), Title = 'Pathology', UrlName = 'pathology1')
        };
        List<List<SObject>> mockSObjectCourt = new List<List<SObject>>{ (List<SObject>)mockArticlesCourt };
        List<List<SObject>> mockSObjectPathology = new List<List<SObject>>{ (List<SObject>)mockArticlesPathology };
        
        List<knowledge__DataCategorySelection> mockCategories = new List<knowledge__DataCategorySelection>{
            new knowledge__DataCategorySelection(DataCategoryName = 'Court', DataCategoryGroupName = 'Legal', ParentId = mockArticlesCourt.get(0).Id),
            new knowledge__DataCategorySelection(DataCategoryName = 'Pathology', DataCategoryGroupName = 'Legal', ParentId = mockArticlesPathology.get(0).Id)
        };

        mocks.startStubbing();
        mocks.when(selectorMock.getArticlesByCategoryGroup('Court')).thenReturn(mockSObjectCourt);
        mocks.when(selectorMock.getArticlesByCategoryGroup('Pathology')).thenReturn(mockSObjectPathology);
        mocks.when(selectorMock.getDataCategories()).thenReturn(mockCategories);
        mocks.stopStubbing();
        
        KnowledgeService.IKnowledgeService service = new KnowledgeService.KnowledgeServiceImpl(selectorMock);
        BoardArticlesController.setKnowledgeService(service);
        Map<Id, Map<String, Object>> result = BoardArticlesController.firstFilteredArticlesSearch('Legal', 'Court', 'Pathology');

        System.assertNotEquals(0, result.size());
    }

    @IsTest
    static void testSearchArticlesByParam() {
        
        fflib_ApexMocks mocks = new fflib_ApexMocks();
        KnowledgeSelector selectorMock = (KnowledgeSelector) mocks.mock(KnowledgeSelector.class);

        List<Knowledge__kav> mockArticlesPathology = new List<Knowledge__kav>{
            new Knowledge__kav(Id = fflib_IdGenerator.generate(Knowledge__kav.sObjectType), Title = 'Pathology', UrlName = 'pathology1')
        };
        List<List<SObject>> mockSObjectPathology = new List<List<SObject>>{ (List<SObject>)mockArticlesPathology };
        
        List<knowledge__DataCategorySelection> mockCategories = new List<knowledge__DataCategorySelection>{
            new knowledge__DataCategorySelection(DataCategoryName = 'Pathology', DataCategoryGroupName = 'Medical', ParentId = mockArticlesPathology.get(0).Id)
        };

        mocks.startStubbing();
        mocks.when(selectorMock.getArticlesByCategoryGroup('Pathology')).thenReturn(mockSObjectPathology);
        mocks.when(selectorMock.getDataCategories()).thenReturn(mockCategories);
        mocks.stopStubbing();

        KnowledgeService.IKnowledgeService service = new KnowledgeService.KnowledgeServiceImpl(selectorMock);
        BoardArticlesController.setKnowledgeService(service);
        Map<Id, Map<String, Object>> result = BoardArticlesController.searchArticlesByParam('Medical', 'Pathology');

        System.assertNotEquals(0, result.size());
    }
}