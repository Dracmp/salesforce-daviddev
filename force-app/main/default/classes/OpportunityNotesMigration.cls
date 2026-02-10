public class OpportunityNotesMigration implements Database.Batchable<sObject> {
    public Database.QueryLocator start(Database.BatchableContext BC) {
        String query = 'SELECT Id, Title, FileType FROM ContentDocument WHERE Title LIKE \'%valoraci%n%\' AND FileType = \'SNOTE\'';

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<ContentDocument> scope) {
        ContentDocumentService.linkAssessmentNoteToAccount(scope);
    }

    public void finish(Database.BatchableContext BC) {
    }
}