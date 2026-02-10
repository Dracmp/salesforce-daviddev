public without sharing class DiseaseDetailSelector extends fflib_SObjectSelector{
    public Schema.SObjectType getSObjectType(){
        return DiseaseDetail__c.sObjectType;
    }

    public List<Schema.SObjectField> getSObjectFieldList(){
        return new List<Schema.SObjectField> {            
            DiseaseDetail__c.Id
        };
    }

    public List<DiseaseDetail__c> selectById(Set<Id> idSet){
        return (List<DiseaseDetail__c>) selectSObjectsById(idSet);
    }

     public List<DiseaseDetail__c> selectByConvertedAccount(Set<String> accountSet){       
        return (List<DiseaseDetail__c>) Database.query(
            newQueryFactory().
                setCondition('Lead__r.ConvertedAccountId IN :accountSet').
                toSOQL()
        );
    }
}