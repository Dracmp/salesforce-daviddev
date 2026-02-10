@isTest(SeeAllData=true)
private class GoogleCalloutTest {
	
	@isTest
	static void itShould() {
		Test.setMock(HttpCalloutMock.class, new GoogleCalloutMock());
		Test.startTest();
		GoogleStorageCallout callout = new GoogleStorageCallout('Test object ID');
		callout.send();
		System.assertEquals( 200, callout.response.getStatusCode() );
		Test.stopTest();
	}

	@isTest
	static void itShould2() {
		Test.setMock(HttpCalloutMock.class, new GoogleCalloutMock());
		Test.startTest();
		GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator('test');
		GoogleStorageCallout callout = new GoogleStorageCallout('Test object ID', 'test', 'test', 1, GoogleCloudDocumentCreator.Upload.SIMPLE);
		callout.send();
		Test.stopTest();
		System.assertEquals( 200, callout.response.getStatusCode() );
	}

	@isTest
	static void itShould3() {
		Test.setMock(HttpCalloutMock.class, new GoogleCalloutMock());
		Test.startTest();
		GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator('test');
		GoogleStorageCallout callout = new GoogleStorageCallout('Test object ID', 'test', 'test', 1, GoogleCloudDocumentCreator.Upload.RESUMABLE_CREATION);
		callout.send();
		Test.stopTest();
		System.assertEquals( 200, callout.response.getStatusCode() );
	}

	@isTest
	static void itShould4() {
		Test.setMock(HttpCalloutMock.class, new GoogleCalloutMock());
		Test.startTest();
		GoogleCloudDocumentCreator creator = new GoogleCloudDocumentCreator('test');
		GoogleStorageCallout callout = new GoogleStorageCallout('Test object ID', 'test', 'rere', GoogleCloudDocumentCreator.Upload.RESUMABLE_UPLOAD,1,10, 100);
		callout.send();
		Test.stopTest();
		System.assertEquals( 200, callout.response.getStatusCode() );
	}

}