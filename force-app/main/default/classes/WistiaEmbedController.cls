public without sharing class WistiaEmbedController {

    private static final String DEFAULT_VIDEO_ID = System.Label.DEFAULT_PRESENTATION_VIDEO_ID;
    private static final String ATTRIBUTE_NAME_VIDEO_ID = 'vid';

    public WistiaEmbedController() {}

    public String getVideoId() {
        String videoId = ApexPages.currentPage().getParameters().get(ATTRIBUTE_NAME_VIDEO_ID);            
        if (String.isBlank(videoId)) {
            videoId = DEFAULT_VIDEO_ID;
        }
        return videoId;
    }
}