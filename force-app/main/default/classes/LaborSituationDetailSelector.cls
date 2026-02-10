public without sharing class LaborSituationDetailSelector extends fflib_SObjectSelector{
    public Schema.SObjectType getSObjectType(){
        return LaborSituationDetail__c.sObjectType;
    }

    public List<Schema.SObjectField> getSObjectFieldList(){
        return new List<Schema.SObjectField> {            
            LaborSituationDetail__c.Id
        };
    }

    public List<LaborSituationDetail__c> selectById(Set<Id> idSet){
        return (List<LaborSituationDetail__c>) selectSObjectsById(idSet);
    }

     public List<LaborSituationDetail__c> selectByConvertedAccount(Set<String> accountSet){       
        return (List<LaborSituationDetail__c>) Database.query(
            newQueryFactory().
                setCondition('Lead__r.ConvertedAccountId IN :accountSet').
                toSOQL()
        );
    }
}