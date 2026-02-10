public with sharing class CaseCommentTimelineController {
    @AuraEnabled(cacheable=true)
    public static List<CommentWrapper> getComments(
        Id caseId,
        String filterBy,
        String sortOrder,
        Integer limitSize,
        String searchTerm,
        Integer offset
    ) {
        Id accountId;
        try {
            List<Case> caseList = [SELECT AccountId FROM Case WHERE Id = :caseId LIMIT 1];
            if (!caseList.isEmpty()) {
                accountId = caseList[0].AccountId;
            }
        } catch (Exception e) {
            accountId = null;
        }

        List<String> predicates = new List<String>();
        predicates.add('ParentId = :caseId');

        Id customerUserId;
        try {
            Account acc2 = [SELECT ContactID__c FROM Account WHERE Id = :accountId];
            if (acc2.ContactID__c != null) {
                List<User> userMatches = [SELECT Id FROM User WHERE ContactId = :acc2.ContactID__c LIMIT 1];
                if (!userMatches.isEmpty()) {
                    customerUserId = userMatches[0].Id;
                }
            }
        } catch (Exception e) {
            customerUserId = null;
        }

        // Actor filters
        if (filterBy == 'customer') {
            if (customerUserId != null) {
                predicates.add('CreatedById = :customerUserId');
            } else {
                predicates.add('CreatedById = null');
            }
        } else if (filterBy == 'us') {
            if (customerUserId != null) {
                predicates.add('CreatedById != :customerUserId');
            }
        }

        // Date literals
        if (filterBy == 'thisMonth') {
            predicates.add('CreatedDate = THIS_MONTH');
        } else if (filterBy == 'lastMonth') {
            predicates.add('CreatedDate = LAST_MONTH');
        } else if (filterBy == 'last3Months') {
            predicates.add('CreatedDate = LAST_N_DAYS:90');
        } else if (filterBy == 'lastYear') {
            predicates.add('CreatedDate = LAST_N_DAYS:365');
        }

        // Text search
        if (searchTerm != null && searchTerm.trim().length() >= 3) {
            String pattern = '%' + searchTerm.trim() + '%';
            predicates.add('CommentBody LIKE :pattern');
        }

        String whereClause = String.join(predicates, ' AND ');

        String query = 'SELECT Id, CommentBody, CreatedDate, CreatedBy.Name, CreatedById' +
                       ' FROM CaseComment' +
                       ' WHERE ' + whereClause +
                       ' ORDER BY CreatedDate ' + sortOrder +
                       ' LIMIT ' + limitSize + ' OFFSET ' + offset;

        List<CaseComment> comments = Database.query(query);

        List<CommentWrapper> wrapped = new List<CommentWrapper>();
        for (CaseComment cc : comments) {
            wrapped.add(new CommentWrapper(cc, customerUserId));
        }
        return wrapped;
    }

    public class CommentWrapper {
        @AuraEnabled public String id;
        @AuraEnabled public String body;
        @AuraEnabled public String createdBy;
        @AuraEnabled public DateTime createdDate;
        @AuraEnabled public Boolean isCustomer;

        public CommentWrapper(CaseComment cc, Id customerUserId) {
            this.id = cc.Id;
            this.body = cc.CommentBody;
            this.createdBy = cc.CreatedBy.Name;
            this.createdDate = cc.CreatedDate;
            this.isCustomer = cc.CreatedById == customerUserId;
        }
    }
}