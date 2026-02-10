public with sharing class SObjectRepository {
	public SObjectRepository() {
	}

	public static SObject getRecordAllFields(String recordId, String objectType) {
        try {
            return (SObject) Database.query( getQuery(recordId, objectType) );
        } catch(Exception e) {
            return null;
        }
    }
    
    public static Set<String> getAllFieldsQueryString(DescribeSObjectResult describe) {
        return describe.fields.getMap().keySet();
    }

    public static String createQueryString(Set<String> allFields, Id recordId, String obj) {
        return 'SELECT ' + String.join(new List<String>(allFields), ',') + ' FROM ' + obj + ' WHERE Id = \'' + recordId + '\'' + ' LIMIT 1';
    }

	public static DescribeSObjectResult getDescribeObject(String objectType) {
        return Schema.getGlobalDescribe().get(objectType).newSObject().getSObjectType().getDescribe();
	} 

    private static String getQuery(String recordId, String objectType) {
        return createQueryString(getAllFields(getDescribeObject(objectType)), recordId, objectType);
    }

    private static Set<String> getAllFields(DescribeSObjectResult describeObject) {
        return getAllFieldsQueryString(describeObject);
    }
}