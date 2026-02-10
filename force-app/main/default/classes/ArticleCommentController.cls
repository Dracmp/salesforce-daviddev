public without sharing class ArticleCommentController {
    private static ArticleCommentService.IArticleCommentService articleCommentService = new ArticleCommentService.ArticleCommentServiceImpl();

    @AuraEnabled
        public static Map<String, Object> getCommentList(Id articleParentId) {
        Map<String, Object> response = new Map<String, Object>();
        Map<Id, Article_Comment__c> comments = articleCommentService.getArticleCommentByParent(articleParentId);
            
        if (comments != null && !comments.isEmpty()){
            response.put('success', true);
            response.put('data', comments);     
        } else{
            response.put('success', false);
            response.put('error', 'error');
        }
        return response;
    }

    @AuraEnabled
    public static Map<String, Object> createComment(Id articleParentId, String comment, String articleUrl) {
        Map<String, Object> response = new Map<String, Object>();
        try {
            articleCommentService.createComment(articleParentId, comment, articleUrl);
            response.put('success', true);
        } catch (Exception e) {
            response.put('success', false);
            response.put('error', e.getMessage());
        }
        return response;
    }

    @AuraEnabled
    public static Map<String, Object> deleteComment(Id commentId) {
        Map<String, Object> response = new Map<String, Object>();
        try {
            articleCommentService.deleteComment(commentId);
            response.put('success', true);
        } catch (Exception e) {
            response.put('success', false);
            response.put('error', e.getMessage());
        }
        return response;
    }

    @AuraEnabled
    public static Map<String, Object> createCommentResponse(Id articleParentId, Id commentParentId, String responseText, String articleUrl, Id notificationReceiverId) {
        Map<String, Object> response = new Map<String, Object>();
        try {
            articleCommentService.createCommentResponse(articleParentId, commentParentId, responseText, articleUrl, notificationReceiverId);
            response.put('success', true);
        } catch (Exception e) {
            response.put('success', false);
            response.put('error', e.getMessage());
        }
        return response;
    }
}