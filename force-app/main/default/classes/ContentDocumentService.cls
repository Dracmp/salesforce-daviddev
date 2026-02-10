public without sharing class ContentDocumentService {

    public static void linkAssessmentNoteToAccount(List<ContentDocument> documents) {
        Set<Id> contentDocumentIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();
        Map<Id, Set<Id>> requiredAccountLinks = new Map<Id, Set<Id>>();
        Map<Id, Set<Id>> existingAccountLinks = new Map<Id, Set<Id>>();

        for (ContentDocument cd : documents) {
            if (
                String.isNotBlank(cd.Title) &&
                String.isNotBlank(cd.FileType) &&
                cd.FileType == 'SNOTE' &&
                (cd.Title.containsIgnoreCase('valoracion') || cd.Title.containsIgnoreCase('valoración'))
            ) {
                contentDocumentIds.add(cd.Id);
            }
        }
        
        if (contentDocumentIds.isEmpty()) {
            return;
        }

        for (ContentDocumentLink l : [
            SELECT Id, ContentDocumentId, TYPEOF LinkedEntity WHEN Opportunity THEN AccountId END
            FROM ContentDocumentLink
            WHERE ContentDocumentId IN :contentDocumentIds]
        ) {
            if (l.LinkedEntity instanceof Opportunity) {
                Opportunity o = l.LinkedEntity;
                if (String.isNotBlank(o.AccountId)) {
                    if (requiredAccountLinks.containsKey(l.ContentDocumentId)) {
                        requiredAccountLinks.get(l.ContentDocumentId).add(o.AccountId);
                    } else {
                        requiredAccountLinks.put(
                            l.ContentDocumentId,
                            new Set<Id>{o.AccountId}
                        );
                    }
                }
            }
        }

        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ ContentDocumentLink.SObjectType }
        );

        if (requiredAccountLinks.isEmpty()) {
            return;
        }

        for (ContentDocumentLink l : [
            SELECT Id, ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE ContentDocumentId IN :requiredAccountLinks.keySet()
            ]
        ) {
            if (l.LinkedEntityId.getSobjectType() == Schema.Account.SObjectType) {
                if (existingAccountLinks.containsKey(l.ContentDocumentId)) {
                    existingAccountLinks.get(l.ContentDocumentId).add(l.LinkedEntityId);
                } else {
                    existingAccountLinks.put(
                        l.ContentDocumentId,
                        new Set<Id>{l.LinkedEntityId}
                    );
                }
            }
        }

        for (Id contentDocumentId : requiredAccountLinks.keySet()) {
            if (existingAccountLinks.containsKey(contentDocumentId)) {
                for (Id accountId : requiredAccountLinks.get(contentDocumentId)) {
                    if (existingAccountLinks.get(contentDocumentId).contains(accountId)) {
                        continue;
                    }

                    uow.registerNew(new ContentDocumentLink(
                        ContentDocumentId = contentDocumentId,
                        LinkedEntityId = accountId
                    ));
                }
                continue;
            }

            for (Id accountId : requiredAccountLinks.get(contentDocumentId)) {
                uow.registerNew(new ContentDocumentLink(
                    ContentDocumentId = contentDocumentId,
                    LinkedEntityId = accountId
                ));
            }
        }

        uow.commitWork();
    }
}