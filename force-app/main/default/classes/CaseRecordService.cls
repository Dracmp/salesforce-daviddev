public with sharing class CaseRecordService {

    private static final String OTHER = 'Other';

    public CaseRecordService() {}

    public static void updateCaseRecordCheckbox(Id documentId, String name, Id recordId) {
        CaseRecord__c record;
        try {
            record = (CaseRecord__c) SObjectRepository.getRecordAllFields(recordId, getObjectNameFromId(recordId));
        } catch(Exception e) {
        }
        if (record.Id != null && !name.equalsIgnoreCase(OTHER)) {
            record.put(name, false);
            update record;
        }
    }

    public static String getObjectNameFromId(Id recordId) {
        return recordId.getSObjectType().getDescribe().getName();
    }

    public static Boolean isCaseRecord(Id parentId) {
        return getObjectNameFromId(parentId).equalsIgnoreCase(Quip.CASERECORD_TYPE);
    }

    public static void updateRecord(Id parentId, String field) {
        CaseRecord__c record = (CaseRecord__c) SObjectRepository.getRecordAllFields(
            parentId, CaseRecordService.getObjectNameFromId(parentId)
        );
        if ( (Boolean) record.get(field)) {
            record.put(field, false);
        } else {
            record.put(field, true);
        }
        update record;
    }

    public static String getDisplayName(String field, String documentName, String userProvidedName) {
        String displayName;
        if (!field.equalsIgnoreCase(OTHER)) {
            displayName = CaseRecord__c.SObjectType.getDescribe().fields.getMap().get(field).getDescribe().getLabel();
        } else {
            displayName = String.isBlank(userProvidedName) ? documentName : userProvidedName;
        }
        return displayName;
    }
}