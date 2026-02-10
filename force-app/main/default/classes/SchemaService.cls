public without sharing class SchemaService {
    public static String getLabel(String value, Schema.SObjectField field) {
        if (String.isBlank(value) || field == null) {
            return '';
        }

        Map<String, String> values = new Map<String, String>();

        for (Schema.PicklistEntry e : field.getDescribe().getPicklistValues()) {
            values.put(e.getValue(), e.getLabel());
        }

        if (values.containsKey(value)) {
            return values.get(value);
        }

        return value;
    }
}