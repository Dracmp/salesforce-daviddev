public without sharing class ConsultationBookingController extends CurrentUser {

    private static final String DEFAULT_CONSULTATION_URL = System.Label.DEFAULT_CONSULTATION_URL;

    public ConsultationBookingController() {
        super();
    }

    public String getBookingURL() {
        if (String.isNotBlank(this.assignedLawyer.PrivateConsultationURL__c)) {
            return this.assignedLawyer.PrivateConsultationURL__c;
        }
        return DEFAULT_CONSULTATION_URL;
    }
}