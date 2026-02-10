public without sharing class MyAssessmentController {

    @AuraEnabled(cacheable=true)
    public static List<Case> getAssessments() {
        return new List<Case>([
            SELECT Id
            FROM Case
            WHERE
                RecordType.DeveloperName = 'Valoracion_Premium' AND
                IsClosed = FALSE AND
                AccountId IN (SELECT AccountId FROM User WHERE Id = :UserInfo.getUserId())
            ORDER BY CreatedDate DESC
        ]);
    }
}