public without sharing class ChatterNotificationService {
    
    public interface IChatterNotificationService {
        void sendChatterPost(Id userId, String message);
    }

    public without sharing class ChatterNotificationServiceImpl implements IChatterNotificationService {

        public void sendChatterPost(Id notificationReceiverId, String message){
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ FeedItem.sObjectType});

            SavePoint sp = Database.setSavePoint();

            FeedItem feedItem = new FeedItem();
            feedItem.ParentId = notificationReceiverId; 
            feedItem.Body = message;

            try {
                uow.registerNew(feedItem);
                uow.commitWork();
            } catch(DmlException e) {
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        }
    }
}