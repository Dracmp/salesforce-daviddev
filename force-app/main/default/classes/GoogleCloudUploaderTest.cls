@isTest(SeeAllData=true)
private class GoogleCloudUploaderTest {

	@isTest
	static void itShould1() {
		Test.startTest();
		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;
		GoogleCloudUploader uploader = new GoogleCloudUploader();
		uploader.objectType = 'Account';
		uploader.isReady = true;
		uploader.recordid = acc.id;
		uploader.getDocuments();

		System.assertEquals( new List<ExternalDocument__c>(), uploader.documents );
		Test.stopTest();
	}

	@isTest
	static void itShould2() {
		RemoteActionResponse resp = new RemoteActionResponse('success', 'test');
		Test.setMock(HttpCalloutMock.class, new GoogleCalloutMock());
		Test.startTest();
		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;
		RemoteActionResponse result = GoogleCloudUploader.doUploadDocument(
			acc.Id, 'test2jpg','test2.jpg','test2jpg', 1000, 'Other', 'test');
		System.assertEquals( resp.status, result.status );
		Test.stopTest();
	}
}