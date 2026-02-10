public without sharing class WelcomeVideoController {

    private static final String ACTION_TYPE_DISMISS_VIDEO = 'Welcome video dismissed';
    private static final String ACTION_TYPE_POSTPONE_VIDEO = 'Welcome video postponed';
    private static final String DEFAULT_PRESENTATION_VIDEO_ID = System.Label.DEFAULT_PRESENTATION_VIDEO_ID;

    @AuraEnabled
    public static VideoDetails getCurrentUserVideoDetails() {
        return new VideoDetails(getActiveWelcomeVideoUserActions().isEmpty());
    }

    public static List<ActionHistoryItem__c> getActiveWelcomeVideoUserActions() {
        return [
            SELECT 
                Id
            FROM
                ActionHistoryItem__c
            WHERE
                User__c = :UserInfo.getUserId()
            AND (
                Action__c = :ACTION_TYPE_DISMISS_VIDEO OR (Action__c = :ACTION_TYPE_POSTPONE_VIDEO 
                        AND CreatedDate >= TODAY)
            )
            LIMIT
                1
        ];
    }

    @AuraEnabled
    public static void dismissVideo() {
        insert new ActionHistoryItem__c (
            User__c = UserInfo.getUserId(),
            Action__c = ACTION_TYPE_DISMISS_VIDEO
        );
    }

    @AuraEnabled
    public static void postponeVideo() {
        insert new ActionHistoryItem__c (
            User__c = UserInfo.getUserId(),
            Action__c = ACTION_TYPE_POSTPONE_VIDEO
        );
    }

    public class VideoDetails {

        @AuraEnabled public Boolean showVideo;
        @AuraEnabled public String videoId;

        public VideoDetails(Boolean showVideo) {
            this.showVideo = showVideo;
            if (showVideo) {
                this.videoId = getCurrentUserVideoId();
            }
        }

        private String getCurrentUserVideoId() {
            return DEFAULT_PRESENTATION_VIDEO_ID;
        }
    } 
}