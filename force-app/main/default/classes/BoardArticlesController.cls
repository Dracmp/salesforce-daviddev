public with sharing class BoardArticlesController {

    private static KnowledgeService.IKnowledgeService knowledgeService = new KnowledgeService.KnowledgeServiceImpl(new KnowledgeSelector());

    @AuraEnabled(cacheable=true)
    public static Map<Id, Map<String, Object>> firstFilteredArticlesSearch(String groupName, String court, String pathology) {
        Map<Id, Map<String, Object>> mapFisrtSearch = knowledgeService.getArticlesFirstSearch(groupName, court, pathology);
        return mapFisrtSearch;
    }

    @AuraEnabled(cacheable=true)
    public static Map<Id, Map<String, Object>> searchArticlesByParam(String groupName, String param) {
        Map<Id, Map<String, Object>> mapArticlesParam = knowledgeService.getArticlesByParam(groupName, param);
        return mapArticlesParam;
    }

    @TestVisible
    static void setKnowledgeService(KnowledgeService.IKnowledgeService mockService) {
        knowledgeService = mockService;
    }
}