public with sharing class PremiumCustomCommentsController extends CurrentUser {
   
    public PremiumCustomCommentsController(){
        super();
    }

    @AuraEnabled(cacheable=true)
    public static List<CaseComment> getCaseComments(String caseId){
        return [SELECT Id, ParentId, Parent.ContactId, CreatedDate, CommentBody, CreatedBy.Name, IsPublished, LastModifiedDate, LastModifiedById
                FROM CaseComment
                WHERE ParentId =:caseId
                WITH SECURITY_ENFORCED
                ORDER BY CreatedDate desc
        ]; 
    }

    @AuraEnabled
    public static CaseComment addCaseComment(String caseId, String comment) {
        CaseComment caseComment = new CaseComment(ParentId=caseId, CommentBody = comment);
        insert caseComment;
        return caseComment;
    }    
}