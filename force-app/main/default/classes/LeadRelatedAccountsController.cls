// LeadRelatedAccountsController.cls
// Purpose: Finds Accounts that match a Lead by phone and/or email,
// and returns them along with their 3 most recent related Opportunities.

public with sharing class LeadRelatedAccountsController {
    // ---------------------------
    // Data Transfer Objects (DTOs)
    // ---------------------------
    public class OpportunityDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String stageName;
        @AuraEnabled public Date createdDate;
        @AuraEnabled public String ownerName;
        @AuraEnabled public String recordUrl;

        public OpportunityDTO(Opportunity o) {
            id = o.Id;
            name = o.Name;
            stageName = o.StageName;
            createdDate = Date.valueOf(o.CreatedDate.date());
            ownerName = (o.Owner != null) ? o.Owner.Name : null;
            recordUrl = '/lightning/r/Opportunity/' + o.Id + '/view';
        }
    }

    public class AccountDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String phone;
        @AuraEnabled public String email;
        @AuraEnabled public Date createdDate;
        @AuraEnabled public String recordUrl;
        @AuraEnabled public String oppListUrl; // Link to "View All" opportunities
        @AuraEnabled public String matchType;  // phone / email / both / unknown
        @AuraEnabled public List<OpportunityDTO> opportunities = new List<OpportunityDTO>();
        @AuraEnabled public Integer totalOpportunities;
    }

    // -------------------------------------------------
    // Main method: Find Accounts matching Lead by phone/email
    // -------------------------------------------------
    @AuraEnabled(cacheable=true)
    public static List<AccountDTO> findRelatedAccounts(Id leadId) {
        if (leadId == null) return new List<AccountDTO>();

        Lead l = [SELECT Id, Email, Phone FROM Lead WHERE Id = :leadId LIMIT 1];

        String leadEmail = (l.Email != null) ? l.Email.trim() : null;
        String leadPhone = (l.Phone != null) ? l.Phone.trim() : null;

        if (String.isBlank(leadEmail) && String.isBlank(leadPhone))
            return new List<AccountDTO>();

        Map<String, Schema.SObjectField> accFields = Schema.SObjectType.Account.fields.getMap();
        Boolean hasEmailCustom = accFields.containsKey('Email__c');
        Boolean hasPersonEmail = accFields.containsKey('PersonEmail');

        // -------------------------------
        // Build WHERE clause dynamically
        // -------------------------------
        List<String> clauses = new List<String>();

        // Phone matching (includes PersonMobilePhone for Person Accounts)
        if (!String.isBlank(leadPhone)) {
            clauses.add('(Phone = :leadPhone OR PersonMobilePhone = :leadPhone)');
        }

        // Email matching
        if (!String.isBlank(leadEmail)) {
            if (hasEmailCustom) clauses.add('(Email__c = :leadEmail)');
            if (hasPersonEmail) clauses.add('(PersonEmail = :leadEmail)');
        }

        if (clauses.isEmpty()) return new List<AccountDTO>();

        // --------------------------------------------------------
        // Single SOQL query: Accounts + 3 most recent Opportunities
        // --------------------------------------------------------
        String soql =
            'SELECT Id, Name, Phone, PersonMobilePhone, CreatedDate' +
            (hasEmailCustom ? ', Email__c' : '') +
            (hasPersonEmail ? ', PersonEmail' : '') +
            ', (SELECT Id, Name, StageName, CreatedDate, Owner.Name ' +
            'FROM Opportunities ORDER BY CreatedDate DESC LIMIT 3)' +
            ' FROM Account WHERE ' + String.join(clauses, ' OR ');

        List<Account> accounts = (List<Account>) Database.query(soql);
        if (accounts.isEmpty()) return new List<AccountDTO>();
       
        // Fetch total opportunity counts for each account
            Map<Id, Integer> oppCounts = new Map<Id, Integer>();
            for (AggregateResult ar : [
                SELECT AccountId, COUNT(Id) total
                FROM Opportunity
                WHERE AccountId IN :accounts
                GROUP BY AccountId
            ]) {
                oppCounts.put((Id) ar.get('AccountId'), (Integer) ar.get('total'));
            }

        // ------------------------
        // Build DTOs for the LWC
        // ------------------------
        List<AccountDTO> result = new List<AccountDTO>();

        for (Account a : accounts) {
            AccountDTO dto = new AccountDTO();
            dto.id = a.Id;
            dto.name = a.Name;
            dto.phone = a.Phone;
            dto.createdDate = Date.valueOf(a.CreatedDate.date());
            dto.recordUrl = '/lightning/r/Account/' + a.Id + '/view';
            Integer totalOpps = oppCounts.containsKey(a.Id) ? oppCounts.get(a.Id) : 0;
            dto.totalOpportunities = totalOpps;
            if (totalOpps > 3) {
                dto.oppListUrl =
                    '/lightning/cmp/force__dynamicRelatedListViewAll' +
                    '?force__flexipageId=Account_Record_Page' +
                    '&force__cmpId=lst_dynamicRelatedList' +
                    '&force__recordId=' + a.Id;
            }

            // Determine which email field applies
            if (hasEmailCustom && a.get('Email__c') != null)
                dto.email = String.valueOf(a.get('Email__c'));
            else if (hasPersonEmail && a.get('PersonEmail') != null)
                dto.email = String.valueOf(a.get('PersonEmail'));

            // ------------------------
            // Determine match type
            // ------------------------
            Boolean matchByPhone = false;
            if (!String.isBlank(leadPhone)) {
                String accPhone = (String)a.get('Phone');
                String accMobile = (Schema.SObjectType.Account.fields.getMap().containsKey('PersonMobilePhone'))
                    ? (String)a.get('PersonMobilePhone')
                    : null;
                if (leadPhone == accPhone || leadPhone == accMobile) {
                    matchByPhone = true;
                }
            }

            Boolean matchByEmail = (!String.isBlank(leadEmail) && leadEmail == dto.email);

            if (matchByPhone && matchByEmail) dto.matchType = 'both';
            else if (matchByPhone) dto.matchType = 'phone';
            else if (matchByEmail) dto.matchType = 'email';
            else dto.matchType = 'unknown';

            // Add up to 3 most recent Opportunities
            if (a.Opportunities != null && !a.Opportunities.isEmpty()) {
                for (Opportunity o : a.Opportunities) {
                    dto.opportunities.add(new OpportunityDTO(o));
                }
            }

            result.add(dto);
        }

        return result;
    }
}