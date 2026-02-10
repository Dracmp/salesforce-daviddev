@isTest(SeeAllData=true)
private class GoogleCloudDocumentCreatorTest {
	
	@isTest
	static void itShould1() {

		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Civil: Monitorio').getRecordTypeId();
		CaseRecord__c rec = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.id);
		insert rec;

		GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator(rec.Id, 'test2.jpg', 1000, 'test', 'test');
		RemoteActionResponse resp = new RemoteActionResponse('warning', null);
		System.assertEquals( resp.status, creator.upload().status );
	}

	@isTest
	static void itShould2() {
		RemoteActionResponse resp = new RemoteActionResponse('error', 'test');
		Test.setMock(HttpCalloutMock.class, new GoogleCalloutMock());
		Test.startTest();
		GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator('test2.jpg');
		creator.remove();
		System.assertEquals( resp.status, creator.remove().status );
		Test.stopTest();
	}

	@isTest
	static void itShould3() {
		RemoteActionResponse resp = new RemoteActionResponse('success', 'test');
		Test.setMock(HttpCalloutMock.class, new GoogleCalloutMock());
		Test.startTest();


		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Civil: Monitorio').getRecordTypeId();
		CaseRecord__c rec = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.id);
		insert rec;


		GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator(rec.Id, 'test2jpg','test2.jpg','test2jpg', 1000, 'test', 'ICAMSRPCitation__c');
		creator.upload();
		System.assertEquals( resp.status, creator.upload().status );
		Test.stopTest();
	}

	@isTest
	static void itShould4() {
		RemoteActionResponse resp = new RemoteActionResponse('success', 'ok');
		Test.setMock(HttpCalloutMock.class, new GoogleCalloutMock());
		Test.startTest();


		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Civil: Monitorio').getRecordTypeId();
		CaseRecord__c rec = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.id);
		insert rec;

		GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator(rec.Id, 'test2jpg','test2.jpg','test2.jpg','test2.jpg', 1000, 100,100, 'ICAMSRPCitation__c', 'test');
		creator.upload();
		System.assertEquals( resp.status, creator.upload().status );
		Test.stopTest();
	}
}