public without sharing class ValAttchmentFieldController {
    
    @AuraEnabled
    public static void updateField(Id recordId, String value, String type, String fieldApiName){

        SObject record = recordId.getSObjectType().newSObject(recordId);

        if(type == 'date') {
            List<String> dateParts = value.split('-');  
            record.put(fieldApiName, Date.newInstance(Integer.valueOf(dateParts[0]), Integer.valueOf(dateParts[1]), Integer.valueOf(dateParts[2])));

        } else if(type == 'checkbox') {
            record.put(fieldApiName, value == 'true' ? true : false);

        } else if(type == 'number') {
            record.put(fieldApiName, Integer.valueOf(value));

        }else {
            record.put(fieldApiName, value);
        }
        update record;
    }
}