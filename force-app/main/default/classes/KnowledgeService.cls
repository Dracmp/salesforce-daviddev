public class KnowledgeService {
    
    public interface IKnowledgeService {
        Map<Id, Map<String, Object>> getArticlesFirstSearch(String groupName, String court, String pathology);
        Map<Id, Map<String, Object>> getArticlesByParam(String groupName, String param);
        Map<String, Object> createArticleByTitle(String title, String cosnulta, String solucion);
    }

    public class KnowledgeServiceImpl implements IKnowledgeService {
        
        private KnowledgeSelector selector;
        private   fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork( new List<Schema.SObjectType>{ Knowledge__kav.sObjectType});

        public KnowledgeServiceImpl(KnowledgeSelector selector) {
            this.selector = selector;
        }

        public Map<Id, Map<String, Object>> getArticlesFirstSearch(String groupName, String court, String pathology){
            Map<Id, Map<String, Object>> articlesCourtMap = getArticlesByField(groupName, court);
            Map<Id, Map<String, Object>> articlesPathologyMap = getArticlesByField(groupName, pathology);
            Map<Id, Map<String, Object>> combinedMap = new Map<Id, Map<String, Object>>();
            
            articlesCourtMap.putAll(articlesPathologyMap);
            combinedMap = articlesCourtMap;
    
            return combinedMap;
        }

        public Map<Id, Map<String, Object>> getArticlesByParam(String groupName, String param){
            Map<Id, Map<String, Object>> articlesParamMap = getArticlesByField(groupName, param);
            return articlesParamMap;
        }

        public Map<String, Object>  createArticleByTitle(String title, String consulta, String solucion){
            Map<String, Object> resultMap = new Map<String, Object>();

            SavePoint sp = Database.setSavePoint();
            String detailsContent = 'Consulta:\n' + consulta + '\n\nSolución:\n' + solucion;

            Knowledge__kav newArticle = new Knowledge__kav(
                Title = title,
                UrlName =  title.replaceAll('\\s+', '-'),
                Details__c = detailsContent,
                RecordTypeId = Schema.SObjectType.Knowledge__kav.getRecordTypeInfosByDeveloperName().get('FAQ').getRecordTypeId()
            );
            
            try {
                uow.registerNew(newArticle);              
                uow.commitWork();

                resultMap.put('success', true);
            } catch (DmlException e) {
                Database.rollback(sp);
                    resultMap.put('success', false);
                    resultMap.put('message', 'Error al crear el articulo: ' + e.getMessage());
                    System.debug('The following exception has occurred: ' + e.getMessage());
            }
    
            return resultMap;
        }

        
        private Map<Id, Map<String, Object>> getArticlesByField(String groupName, String field) {
            Map<Id, Map<String, Object>> articlesMap = new Map<Id, Map<String, Object>>();
            List<List<SObject>> allArticlesByField = selector.getArticlesByCategoryGroup(field);
            List<Knowledge__kav> convertedArticleList = convertObjectList(allArticlesByField);
            articlesMap = createArticleCategoryMap(groupName,convertedArticleList);

            return articlesMap;
        }

        private List<Knowledge__kav> convertObjectList(List<List<SObject>> allArticles){
            List<Knowledge__kav> knowledgeArticles = new List<Knowledge__kav>();
            if (!allArticles.isEmpty()) {
                for (SObject result : allArticles[0]) {
                    knowledgeArticles.add((Knowledge__kav) result);
                }
            }
            
            return knowledgeArticles;  
        }

        
        private  Map<Id, Map<String, Object>> createArticleCategoryMap(String groupName, List<Knowledge__kav> articlesList){

            Map<Id, Map<String, Object>> articlesMap = new Map<Id, Map<String, Object>>();
            Map<String, Object> articleInfo = new Map<String, Object>();
            List<knowledge__DataCategorySelection> allCategories = selector.getDataCategories();

            Set<String> categoryNames = new Set<String>();
            for (knowledge__DataCategorySelection category : allCategories) {
                if (category.DataCategoryGroupName == groupName) {
                    categoryNames.add(category.DataCategoryName);
                }
            }
            

            for (Knowledge__DataCategorySelection category : allCategories) {
                if (categoryNames.contains(category.DataCategoryName)) {
                    for (Knowledge__kav article : articlesList) {
                        if ((article!=null) && (article.Id == category.ParentId)) {
                            articleInfo.put('Title', article.Title);
                            articleInfo.put('Url', article.UrlName);
                            articleInfo.put('Category', category.DataCategoryName);
                            articleInfo.put('CategoryId', category.Id);
                            articlesMap.put(article.Id, articleInfo);
                        }
                    }
                }
            }

            return articlesMap;
        }
    }
}