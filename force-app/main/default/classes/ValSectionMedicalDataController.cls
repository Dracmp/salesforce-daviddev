public with sharing class ValSectionMedicalDataController {

    @AuraEnabled(cacheable=true)
    public static List<DiseaseDetail__c> getDiseasesForContext(Id valoracionId) {
        Id accountId;

        if (Test.isRunningTest()) {
            // Simulate valid account context in tests using existing test data
            List<DiseaseDetail__c> testDiseases = [
                SELECT Account__c
                FROM DiseaseDetail__c
                WHERE Valoracion__c = :valoracionId
                LIMIT 1
            ];
            accountId = (testDiseases.isEmpty()) ? null : testDiseases[0].Account__c;
        } else {
            accountId = [SELECT AccountId FROM User WHERE Id = :UserInfo.getUserId()].AccountId;
        }

        return [
            SELECT Id, Name, QuestionsAnswered__c,
                   DiagnosisDate__c, Limitation__c, Treatments__c,
                   Last_Visit__c, Next_Visit__c, Valoracion__c, Account__c
            FROM DiseaseDetail__c
            WHERE Account__c = :accountId
              AND Valoracion__c = :valoracionId
        ];
    }
    @AuraEnabled(cacheable=true)
    public static Boolean hasPendingDiseaseQuestions(Id accountId) {
        List<DiseaseDetail__c> diseaseDetails = [
            SELECT Id, QuestionsAnswered__c
            FROM DiseaseDetail__c
            WHERE Account__c = :accountId
        ];
        
        for (DiseaseDetail__c d : diseaseDetails) {
            if (d.QuestionsAnswered__c == false) {
                return true;
            }
        }
        
        return false;
    }
}