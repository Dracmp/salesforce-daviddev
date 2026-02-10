public without sharing class CaseService {
    public static void setOwner(List<Case> cases) {
        Set<Id> contactIds = new Set<Id>();

        for (Case c : cases) {
            if (String.isNotBlank(c.ContactId)) {
                contactIds.add(c.ContactId);
            }
        }

        Map<Id, Contact> contacts = new Map<Id, Contact>(
            [
                SELECT Id, PremiumId__c
                FROM Contact
                WHERE Id IN :contactIds AND PremiumId__r.IsActive = TRUE
            ]
        );

        for (Case c : cases) {
            if (String.isNotBlank(c.ContactId) && c.Origin == 'Premium' && contacts.containsKey(c.ContactId)) {
                c.OwnerId = contacts.get(c.ContactId).PremiumId__c;
            }
        }
    }

    @AuraEnabled
    public static void createPersonAccountFromCase(Id caseId) {
        if(String.isBlank(caseId)) {
            return;
        }

        List<Case> cases = new List<Case>([
            SELECT
                Id,
                SuppliedName,
                SuppliedEmail,
                SuppliedPhone,
                ContactId
            FROM Case
            WHERE
                Id = :caseId AND
                ContactId = null
        ]);

        if(cases.isEmpty()) {
            return;
        }

        String firstName = null;
        String lastName = 'Desconocido';
        String phone = null;

        cases[0].SuppliedName = String.isBlank(cases[0].SuppliedName) ? null : cases[0].SuppliedName.normalizeSpace();
        cases[0].SuppliedEmail = String.isBlank(cases[0].SuppliedEmail) ? null : cases[0].SuppliedEmail.normalizeSpace();
        cases[0].SuppliedPhone = String.isBlank(cases[0].SuppliedPhone) ? null : cases[0].SuppliedPhone.normalizeSpace();

        if(String.isNotBlank(cases[0].SuppliedName)) {
            List<String> names = cases[0].SuppliedName.split(' ');
            if(names.size() > 1) {
                firstName = names[0];
                lastName = names[1];
            } else {
                firstName = names[0];
            }
        }

        if(String.isNotBlank(cases[0].SuppliedPhone)) {
            if(Pattern.compile('^\\+\\s*34').matcher(cases[0].SuppliedPhone).find()) {
                phone = cases[0].SuppliedPhone;
            } else {
                phone = '+34 ' + cases[0].SuppliedPhone;
            }
        }

        List<User> users = new List<User>([
            SELECT Id FROM User WHERE Name = 'API'
        ]);

        Account a = new Account(
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId(),
            FirstName = firstName,
            LastName = lastName,
            //LeadStatus__pc = '[MQL] - No contactado',
            LifecycleStageHubspot__pc = 'marketingqualifiedlead',
            Origen_de_la_oportunidad__pc = 'Email',
            PersonEmail = cases[0].SuppliedEmail,
            Phone = phone
        );

        if (!users.isEmpty()) {
            a.OwnerId = users[0].Id;
        }

        insert a;

        List<Account> accounts = new List<Account>([
            SELECT Id, PersonContactId FROM Account WHERE Id = :a.Id
        ]);

        cases[0].ContactId = accounts[0].PersonContactId;
        update cases[0];
    }
}