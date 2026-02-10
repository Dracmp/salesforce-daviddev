public without sharing class ValDiseaseAddController {
    
    @AuraEnabled
    public static void addDisease(Id recordId, String name){

        List<Valoracion__c> lstVal = [SELECT Id, Opportunity__c, Opportunity__r.AccountId, Opportunity__r.Account.Name FROM Valoracion__c WHERE Id = :recordId LIMIT 1];
        List<Disease__c> lstDisease = [SELECT Id FROM Disease__c WHERE Name = :name LIMIT 1];

        Disease__c disease = new Disease__c();
        if(!lstDisease.isEmpty()) {
            disease.Id = lstDisease[0].Id;

        } else {
            disease.name = name;
            insert disease;
        }

        DiseaseDetail__c diseaseDetail = new DiseaseDetail__c(
            Name = lstVal[0].Opportunity__r.Account.Name +' - '+ name,
            Disease__c = disease.Id,
            Valoracion__c = lstVal[0].Id,
            Account__c = lstVal[0].Opportunity__r.AccountId,
            Opportunity__c = lstVal[0].Opportunity__c
        );

        insert diseaseDetail;
    }
}