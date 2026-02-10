@isTest
private class ChatterNotificationServiceTest {

    @isTest
    static void testSendChatterPost_Success() {

        Id userId = [SELECT Id FROM User LIMIT 1].Id;
        String message = 'Test Chatter Message';

        ChatterNotificationService.IChatterNotificationService service = new ChatterNotificationService.ChatterNotificationServiceImpl();

        Test.startTest();
        service.sendChatterPost(userId, message);
        Test.stopTest();

        FeedItem feedItem = [SELECT Id, ParentId, Body FROM FeedItem WHERE ParentId = :userId LIMIT 1];
        System.assertNotEquals(null, feedItem, 'FeedItem should have been created');
    }
}