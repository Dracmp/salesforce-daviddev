@isTest
private class QuipCalloutTest {

	@isTest
	static void getThread() {
		Test.setMock(HttpCalloutMock.class, new QuipCalloutMock(false));
		Test.startTest();
        Map<String, String> result = QuipCallout.getThread('test');
		Test.stopTest();
		System.assertEquals('CATAAAcSu7W', result.get('id'));
	}

	@isTest
	static void getSeveralThreads() {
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
        Map<String, String> result = QuipCallout.getOptions(opp);
		Test.stopTest();
		System.assertEquals(3, result.keySet().size());
	}

	@isTest
	static void createThread() {
		Test.setMock(HttpCalloutMock.class, new QuipCalloutMock(true));
		Test.startTest();
        Map<String, String> result = QuipCallout.createThread('test');
		Test.stopTest();
		System.assertNotEquals(null, result);
	}

	@isTest
	static void addToFolder() {
		Test.setMock(HttpCalloutMock.class, new QuipCalloutMock(true));
		Test.startTest();
        Map<String, String> result = QuipCallout.addToSaved('test');
		Test.stopTest();
		System.assertNotEquals(null, result);
	}
}