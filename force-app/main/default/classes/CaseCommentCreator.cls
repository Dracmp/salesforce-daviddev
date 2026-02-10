public class CaseCommentCreator {
    @InvocableMethod(label='Create Case Comment' description='Creates a case comment as a specific user')
    public static void createCaseComment(List<Request> requests) {
        for (Request req : requests) {
            CaseComment comment = new CaseComment();
            comment.ParentId = req.caseId;
            comment.CommentBody = req.commentBody;
            comment.CreatedById = req.userId;
            comment.IsPublished = true;
            insert comment;
        }
    }

    public class Request {
        @InvocableVariable(label='Case ID' required=true)
        public Id caseId;
        
        @InvocableVariable(label='Comment Body' required=true)
        public String commentBody;
        
        @InvocableVariable(label='User ID' required=true)
        public Id userId;
    }
}