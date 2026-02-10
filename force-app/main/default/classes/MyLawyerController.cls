public without sharing class MyLawyerController extends CurrentUser {

    private static final String DEFAULT_LAWYER_PHOTO_URL = System.Label.DEFAULT_LAWYER_PHOTO_URL;
    private static final String DEFAULT_PRESENTATION_VIDEO_ID = System.Label.DEFAULT_PRESENTATION_VIDEO_ID;
    private static final String DEFAULT_SALESFORCE_USER_AVATAR = 'profilephoto/005/F';
    private static final String LAWYER_SCHOOL = System.Label.LAWYER_SCHOOL;
    private static final String COLEGIATE_NUMBER = System.Label.COLEGIATE_NUMBER;

    public MyLawyerController() {
        super();
    }

    public String getLawyerPhotoURL() {
        if (hasProfilePicture()) {
            return this.assignedLawyer.FullPhotoUrl;
        }
        return DEFAULT_LAWYER_PHOTO_URL;
    }

    private Boolean hasProfilePicture() {
        return String.isNotBlank(this.assignedLawyer.FullPhotoUrl) && 
                !this.assignedLawyer.FullPhotoUrl.endsWith(DEFAULT_SALESFORCE_USER_AVATAR);
    }

    public String getComposedLawyerName() {
        if (String.isNotBlank(this.assignedLawyer.Salutation__c)) {
            return this.assignedLawyer.Salutation__c + ' ' + this.assignedLawyer.Name;
        }
        return this.assignedLawyer.Name;
    }

    public String getComposedLawyerSchool() {
        String composedLawyerSchool = '';
        if (String.isNotBlank(this.assignedLawyer.LawyerSchool__c)) {
            composedLawyerSchool += LAWYER_SCHOOL + ' ' + this.assignedLawyer.LawyerSchool__c;
            if (this.assignedLawyer.ColegiateNumber__c != null) {
                composedLawyerSchool += ' ' + COLEGIATE_NUMBER + ' ' + this.assignedLawyer.ColegiateNumber__c;
            }
        }
        return composedLawyerSchool;
    }

    public String getVideoId() {
        if (String.isNotBlank(this.assignedLawyer.PresentationVideoId__c)) {
            return this.assignedLawyer.PresentationVideoId__c;
        }
        return DEFAULT_PRESENTATION_VIDEO_ID;
    }
}