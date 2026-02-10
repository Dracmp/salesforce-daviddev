public without sharing class CaseRecordRepository {

	public static Map<Id, CaseRecord__c> getCaseRecordsByIds(Set<Id> caseRecordIds) {
		Map<Id, CaseRecord__c> caseRecordIdByCaseRecord = new Map<Id, CaseRecord__c>();
		try {
			Map<Id, CaseRecord__c> query = new Map<Id, CaseRecord__c>([
				SELECT Id, CustomName__c
				FROM CaseRecord__c
				WHERE Id IN: caseRecordIds
			]);
			caseRecordIdByCaseRecord.putAll(query);
		} catch(Exception e) {
		}
		return caseRecordIdByCaseRecord;
	}
}