@isTest
private class QuipTest {

	@isTest
	static void itShould() {
		Id RecordTypeIdContact = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Persona física').getRecordTypeId();
   		Account acc = new Account(RecordTypeID = RecordTypeIdContact, FirstName = 'Anton', LastName ='Solomin');
   		insert acc;
		Opportunity opp = new Opportunity(
			Name = 'Name', 
			CloseDate = Date.Today(),
			AccountId = acc.Id,
			StageName = 'Opportunity'
		);
		insert opp;
		Test.setMock(HttpCalloutMock.class, new QuipCalloutMock(true));
		Test.startTest();
		Quip quip = new Quip();
		quip.recordObjectType = 'Opportunity';
		quip.recordId = opp.Id;
		quip.onLoad();
		quip.setRecordId();
		Test.stopTest();
		//System.assertEquals(3, quip.titleById.keySet().size() );
	}

	@isTest
	static void itShould2() {
		Id RecordTypeIdContact = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Persona física').getRecordTypeId();
   		Account acc = new Account(RecordTypeID = RecordTypeIdContact, FirstName = 'Anton', LastName ='Solomin');
   		insert acc;
		Opportunity opp = new Opportunity(
			Name = 'Name', 
			CloseDate = Date.Today(),
			AccountId = acc.Id,
			StageName = 'Opportunity'
		);
		insert opp;
		insert new QuipTemplate__c(Name = 'Test Title 2');
		Test.setMock(HttpCalloutMock.class, new QuipCalloutMock(false));
		Test.startTest();
		Quip quip = new Quip();
		quip.reportId = opp.id;
		quip.recordObjectType = 'Opportunity';
		quip.opportunity = opp;
		quip.reportName = 'Test Title 2';
		quip.createDocument();
		Test.stopTest();
		System.assertEquals('CATAAAcSu7W', quip.response.get('id'));
	}

	@isTest
	static void itShould3() {
		ExternalDocument__c testDoc = new ExternalDocument__c(
			Service__c = 'Quip',
			DocumentName__c = 'Test'
		);
		insert testDoc;
		Test.setMock(HttpCalloutMock.class, new QuipCalloutMock(false));
		Test.startTest();
		RemoteActionResponse result = Quip.doDeleteDocument(testDoc.DocumentName__c);
		RemoteActionResponse expected = new RemoteActionResponse('success', 'test');
		Test.stopTest();
		System.assertEquals(expected.status , result.status );
	}
}