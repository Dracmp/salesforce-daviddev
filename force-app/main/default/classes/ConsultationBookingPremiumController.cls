public without sharing class ConsultationBookingPremiumController extends CurrentUser {

    private static final String DEFAULT_CONSULTATION_URL = System.Label.DEFAULT_CONSULTATION_URL;

    public ConsultationBookingPremiumController() {
        super();
    }

    public String getURLServicioPremium() {
        if (String.isNotBlank(this.urlServicioPremium)) {
            return this.urlServicioPremium;
        }
        return DEFAULT_CONSULTATION_URL;
    }
}