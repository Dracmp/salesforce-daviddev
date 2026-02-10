public class SampleValidatedIdTemplateController {

	public Services__c services {get;set;}
	public Account account {get;set;}
	public Opportunity opportunity {get;set;}

	public SampleValidatedIdTemplateController() {
		this.services = (Services__c) SObjectRepository.getRecordAllFields(System.currentPageReference().getParameters().get('id'), 'Services__c');
		this.opportunity = (Opportunity) SObjectRepository.getRecordAllFields(this.services.Oportunidad__c, 'Opportunity');
		this.account = (Account) SObjectRepository.getRecordAllFields(this.opportunity.AccountId, 'Account');
	}
}