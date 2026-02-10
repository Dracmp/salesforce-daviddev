@isTest
public class ContractPDFPreviewerTest {

	private static Id servicesId;

	@testSetup
	public static void methodName() {
		Account account = new Account(
			RecordTypeID = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Persona física').getRecordTypeId(),
			FirstName = 'Anton',
			LastName ='Solomin',
			DNI__pc = '12345',
			PersonEmail = 'test@test.com',
			Phone = '+34665999000'
		);
		insert account;
		Opportunity opp = new Opportunity(
			Name = 'Name',
			CloseDate = Date.Today(),
			AccountId = account.Id,
			StageName = 'Opportunity'
		);
		insert opp;
		Services__c services = new Services__c(
			Oportunidad__c = opp.Id,
			Account__c = account.Id,
            ExternalID__c = '1234123'
		);
		insert services;
		servicesId = services.Id;
		insert new QuipTemplate__c(
			RequiredFields__c = 'Name;',
			Name = 'SampleValidatedIdTemplate'
		);
	}

	@isTest
	public static void testPreviewer() {
		//ValidatedIdTemplate__mdt metadata = MetadataGetter.getCustomMetadataRecord();
		PageReference page_reference = Page.ContractPDFPreviewer;
		Test.setCurrentPage(page_reference);
		ApexPages.currentPage().getParameters().put('id', [select id from Services__c WHERE Account__r.PersonEmail = 'test@test.com'][0].Id);
		ApexPages.currentPage().getParameters().put('templateName', 'SampleValidatedIdTemplate');
		Test.startTest();
		ContractPDFPreviewer controller = new ContractPDFPreviewer();
		ContractPDFPreviewer.passTest();
		controller.saveContract();
		//controller.doSyncWithValidatedId();
		Test.stopTest();
	}
}