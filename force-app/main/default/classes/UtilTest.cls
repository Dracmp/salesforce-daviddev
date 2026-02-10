@isTest
private class UtilTest {

	@isTest
	static void itShould() {
		Set<String> result = SObjectRepository.getAllFieldsQueryString( Opportunity.getSObjectType().getDescribe() );
		System.assertNotEquals(null, result.size() );
	}

	@isTest
	static void itShould2() {
		DescribeSObjectResult descrObj = SObjectRepository.getDescribeObject( 'Opportunity' );
		System.assertNotEquals(null, descrObj );
		DescribeSObjectResult descrObj2 = SObjectRepository.getDescribeObject( 'CaseRecord__c' );
		System.assertNotEquals(null, descrObj2 );
		DescribeSObjectResult descrObj3 = SObjectRepository.getDescribeObject( 'Visit__c' );
		System.assertNotEquals(null, descrObj3 );
	}
}