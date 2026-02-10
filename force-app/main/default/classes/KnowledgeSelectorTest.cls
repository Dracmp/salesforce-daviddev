@IsTest
public class KnowledgeSelectorTest {

    @IsTest
    static void testGetDataCategories() {
        
        Test.startTest();
        KnowledgeSelector selector = new KnowledgeSelector();
        List<knowledge__DataCategorySelection> result = selector.getDataCategories();
        Test.stopTest();
        
        System.assertEquals(0, result.size());
    }

    @IsTest
    static void testGetArticlesByCategoryGroup() {
        Test.startTest();
        KnowledgeSelector selector = new KnowledgeSelector();
        List<List<SObject>> result  = selector.getArticlesByCategoryGroup('Test');
        Test.stopTest();
      
        System.assertEquals(1, result.size());
    }
}