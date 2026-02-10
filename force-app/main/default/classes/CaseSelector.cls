public without sharing class CaseSelector extends fflib_SObjectSelector{
    public Schema.SObjectType getSObjectType(){
        return Case.sObjectType;
     }

     public List<Schema.SObjectField> getSObjectFieldList(){
        return new List<Schema.SObjectField> {
            Case.Id, 
            Case.Subject,
            Case.OwnerId,  
            Case.CreatedById,
            Case.CaseNumber,
            Case.Consultation__c,
            Case.Possible_Correct_Option__c,
            Case.Consultation_131_Solution__c
        };
    }

    public List<Case> selectById(Set<Id> recordIds){
        return (List<Case>) selectSObjectsById(recordIds);
     }
}