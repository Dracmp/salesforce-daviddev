public without sharing virtual class CurrentUser {

    public String firstName {get; set;}
    public String lastName {get; set;}
    public String email {get; set;}
    public String urlServicioPremium {get;set;}
    public Boolean isInternalUser {get; set;}
    public User assignedLawyer {get; set;}
    public Contact contact {get; set;}

    public CurrentUser() {
        User currentSalesforceUser = getSalesforceUserById(UserInfo.getUserId());
        this.firstName = currentSalesforceUser.FirstName;
        this.lastName = currentSalesforceUser.LastName;
        this.email = currentSalesforceUser.Email;
        this.urlServicioPremium = currentSalesforceUser.URL_servicio_Premium__c;
        this.isInternalUser = currentSalesforceUser.ContactId == null;
        if (this.isInternalUser) {
            this.assignedLawyer = currentSalesforceUser;
        } else {
            this.contact = getContactById(currentSalesforceUser.ContactId);
            this.assignedLawyer = getSalesforceUserById(this.contact.PremiumId__c);
        }
    }

    private User getSalesforceUserById(Id userId) {
        return [
            SELECT 
                Id, Name, FirstName, LastName, Email, ContactId, PrivateConsultationURL__c, FullPhotoUrl, SmallPhotoUrl,
                PresentationVideoId__c, LawyerSchool__c, Custom_Signature__c, ColegiateNumber__c, Salutation__c,
                Presentation__c, URL_servicio_Premium__c
            FROM
                User
            WHERE
                Id = :userId
        ];
    }

    private Contact getContactById(Id contactId) {
        return [
            SELECT
                Id, PremiumId__c
            FROM
            Contact
            WHERE 
                Id = :contactId 
        ];
    }
}