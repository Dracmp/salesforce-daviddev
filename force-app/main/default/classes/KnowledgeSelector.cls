public class  KnowledgeSelector {

    public List<knowledge__DataCategorySelection> getDataCategories() {
       return [SELECT Id, DataCategoryName, DataCategoryGroupName, ParentId FROM knowledge__DataCategorySelection];
    }

    public List<List<SObject>> getArticlesByCategoryGroup(String words) {
       return [FIND :words IN ALL FIELDS RETURNING Knowledge__kav(Id, Title, UrlName WHERE PublishStatus = 'Online')]; 
    }
}