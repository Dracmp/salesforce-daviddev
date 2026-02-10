public without sharing class LeadSelector extends fflib_SObjectSelector{
    public Schema.SObjectType getSObjectType(){
        return Lead.sObjectType;
    }

    public List<Schema.SObjectField> getSObjectFieldList(){
        return new List<Schema.SObjectField> {
            Lead.MainDisease__c,
            Lead.LeadSource,
            Lead.Email,
            Lead.Name,
            Lead.WorkSituation__c,
            Lead.BuyerPersona__c,
            Lead.LeadScoringBase__c,
            Lead.RegimenCotizado__c,
            Lead.Profession__c,
            Lead.Enfermedad__c,
            Lead.NotificationDate__c,
            Lead.ActualIPGrade__c,
            Lead.OriginalIP__c,
            Lead.LeadScoringYearsCotizados__c,
            Lead.LeadScoringYearsLast10__c,
            Lead.FinePlazo__c,
            Lead.Birthdate__c,
            Lead.DissmisalDate__c,
            Lead.HiringDate__c,
            Lead.Salary__c,
            Lead.OwnerId,
            Lead.Intention__c
        };
    }

    public List<Lead> selectByIdExternalUser(Set<Id> idSet){        
        return (List<Lead>) Database.query( newQueryFactory().setCondition('Id in :idSet').toSOQL() );
    }

    public List<Lead> selectById(Set<Id> idSet){        
        return (List<Lead>) selectSObjectsById(idSet);
    }

    public List<Lead> selectByPhone(String phoneNumber) {
         String phoneWithPrefix = '+34' + phoneNumber;
        return (List<Lead>) Database.query(
            newQueryFactory().
                setCondition('(Phone = :phoneNumber OR Phone = :phoneWithPrefix)' +
                    'AND IsConverted = false').
                toSOQL()
        );
    }

    public List<Lead> selectByEmail(String emailText) {
        return (List<Lead>) Database.query(
            newQueryFactory().
                setCondition('Email = :emailText ' +
                    'AND IsConverted = false').
                toSOQL()
        );
    }
}