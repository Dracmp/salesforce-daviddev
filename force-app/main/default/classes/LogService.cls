public without sharing class LogService {
    @AuraEnabled
    public static Id upsertLog(Log__c record) {
        upsert record;
        return record.Id;
    }

    @AuraEnabled
    public static Id insertLogDetail(LogDetail__c record) {
        insert record;
        return record.Id;
    }
}