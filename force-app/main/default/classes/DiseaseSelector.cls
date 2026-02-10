public without sharing class DiseaseSelector extends fflib_SObjectSelector {

    public Schema.SObjectType getSObjectType(){
        return Disease__c.sObjectType;
    }

    public List<Schema.SObjectField> getSObjectFieldList(){
        return new List<Schema.SObjectField> {
            Disease__c.Id, 
            Disease__c.Name,
            Disease__c.Speciality__c
        };
    }
    
    public List<List<SObject>> getAllDiseaseByParam(String words) {
        return [FIND :words IN ALL FIELDS RETURNING Disease__c (Id, Name, Synonims__c, Speciality__c)]; 
    }

    public List<Disease__c> getDiseaseById (Set<Id> diseaseIds){
        return (List<Disease__c>) Database.query( newQueryFactory().setCondition('Id in :diseaseIds').toSOQL() );
    }

    public List<Disease__c> selectBySpeciality(Set<String> specialities){
        fflib_QueryFactory query = newQueryFactory();
        query.setCondition('Name in :specialities');
        return (List<Disease__c>) Database.query( query.toSOQL() );
    }
}