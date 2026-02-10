public without sharing class ArticleCommentService {
    
    public interface IArticleCommentService {
        void createComment(Id articleParentId, String comment, String articleUrl);
        void createCommentResponse(Id articleParentId, Id commentParentId, String response, String articleUrl, Id notificationReceiverId);
        void deleteComment(Id commentId);
        Map<Id, Article_Comment__c> getArticleCommentByParent(Id articleParentId);
    }

    public without sharing class ArticleCommentServiceImpl implements IArticleCommentService {

        public Map<Id, Article_Comment__c> getArticleCommentByParent(Id articleParentId) {
            List<Article_Comment__c> commentsList = new List<Article_Comment__c>();
            ArticleCommentSelector aCommentSelector = new ArticleCommentSelector();
            Map<Id, Article_Comment__c> mapCommentArticles = new Map<Id, Article_Comment__c>();

            commentsList = aCommentSelector.selectByParentId(articleParentId);
            
            for (Article_Comment__c comment : commentsList) {
                mapCommentArticles.put(comment.Id, comment);
            }

            return mapCommentArticles;
        }
    
        public void createComment(Id articleParentId, String comment, String articleUrl) {

            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ Article_Comment__c.sObjectType});

            SavePoint sp = Database.setSavePoint();

            Article_Comment__c newComment = new Article_Comment__c( 
                Knowledge_Parent__c = articleParentId,
                Body__c = comment);
                    
            try {
                createNewCommentNotification(null, articleParentId, articleUrl);
                sendEmailOnComment(articleUrl, null);
                uow.registerNew(newComment);
                uow.commitWork();
            } catch(DmlException e) {
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        }

        public void createCommentResponse(Id articleParentId, Id commentParentId, String response, String articleUrl, Id notificationReceiverId) {

            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ Article_Comment__c.sObjectType});

            SavePoint sp = Database.setSavePoint();

            Article_Comment__c newComment = new Article_Comment__c(
                Knowledge_Parent__c = articleParentId, 
                Body__c = response, 
                Parent_Comment__c = commentParentId
            );
                    
            try {
                createNewCommentNotification(notificationReceiverId, articleParentId, articleUrl);
                sendEmailOnComment(articleUrl, notificationReceiverId);
                uow.registerNew(newComment);
                uow.commitWork();
            } catch(DmlException e) {
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        }

        public void deleteComment(Id commentId) {
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ Article_Comment__c.sObjectType});

            SavePoint sp = Database.setSavePoint();

            List<Article_Comment__c> commentsList = new List<Article_Comment__c>();
            ArticleCommentSelector aCommentSelector = new ArticleCommentSelector();
            commentsList = aCommentSelector.selectById(new Set<Id> {commentId});
            commentsList.addAll(aCommentSelector.selectChildComment(commentId));
            
            try {
                uow.registerDeleted(commentsList);
                uow.commitWork();
            } catch(DmlException e) {
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        }

        private void createNewCommentNotification(Id notificationReceiverId, Id articleParentId, String articleUrl){
            List<User> userList = new List<User> ();
            UserSelector selector = new UserSelector();
            ChatterNotificationService.IChatterNotificationService chatterService = new ChatterNotificationService.ChatterNotificationServiceImpl();

            if (notificationReceiverId == null){
                userList = selector.selectByProfileName('Responsable jurídico');
                for(User user : userList){
                    if(user.Alias == 'MNH'){
                        notificationReceiverId = user.Id;
                    }
                }
            }

            String message = 'Un nuevo comentario ha sido añadido a un artículo.\n';
                    message += 'Url de artículo: ' + articleUrl;
            
            chatterService.sendChatterPost(notificationReceiverId, message);
        }

        private void sendEmailOnComment(String articleUrl, Id userId) {

            String userEmail;
            List<User> userList = new List<User> ();
            UserSelector selector = new UserSelector();
            EmailNotificationService.IEmailNotificationService emailService = new EmailNotificationService.EmailNotificationServiceImpl();

            if (userId == null){
                userList = selector.selectByProfileName('Responsable jurídico');
                for(User user : userList){
                    if(user.Alias == 'MNH'){
                        userEmail = user.Email;
                    }
                }
            }else {
                userList = selector.selectById(new Set<Id>{userId});
                userEmail = userList.get(0).Email;
            }

            String[] toAddresses = new String[] { userEmail };
            String subject = 'Nuevo comentario en un artículo: '+ articleUrl;
            String body = 'Se ha creado un nuevo comentario en un artículo.';

            emailService.sendEmail(toAddresses, subject, body);
        }
    
    }
}