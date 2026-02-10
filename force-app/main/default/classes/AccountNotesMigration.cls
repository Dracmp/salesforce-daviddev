public class AccountNotesMigration implements Database.Batchable<sObject> {
    public Database.QueryLocator start(Database.BatchableContext BC) {
        String query = 'SELECT Id, Notas__pc FROM Account WHERE NotesCharCount__c = null OR NotesCharCount__c > 0';

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Account> scope) {
        Savepoint sp = Database.setSavepoint();

        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{
                ContentNote.SObjectType,
                ContentDocumentLink.SObjectType,
                Account.SObjectType
            }
        );

        try {
            for (Account a : scope) {
                if (String.isNotBlank(a.Notas__pc)) {
                    ContentNote n = new ContentNote(
                        Title = 'Histórico de notas',
                        Content = Blob.valueOf(a.Notas__pc.trim())
                    );

                    ContentDocumentLink l = new ContentDocumentLink(
                        LinkedEntityId = a.Id,
                        ShareType = 'I'
                    );

                    uow.registerNew(n);
                    uow.registerNew(l, ContentDocumentLink.ContentDocumentId, n);
                }

                a.Notas__pc = null;
                uow.registerDirty(a);
            }
            uow.commitWork();
        } catch (Exception e) {
            Database.rollback(sp);
            System.debug(e);
        }
    }

    public void finish(Database.BatchableContext BC) {
    }
}