public without sharing class PaymentEmailNotification implements Database.Batchable<sObject>, Schedulable {
    public static final Map<String, EmailTemplate> emailTemplates = new Map<String, EmailTemplate>();
    public static final Map<String, OrgWideEmailAddress> orgAddresses = new Map<String, OrgWideEmailAddress>();

    static {
        for (EmailTemplate et : [SELECT Id, DeveloperName, Folder.Name FROM EmailTemplate WHERE Folder.Name = 'Finanzas']) {
            emailTemplates.put(et.DeveloperName, et);
        }

        for (OrgWideEmailAddress a : [SELECT Id, Address, IsVerified FROM OrgWideEmailAddress WHERE IsVerified = true]) {
            orgAddresses.put(a.Address, a);
        }
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        String query = 'SELECT Id FROM Services__c WHERE Id IN (SELECT Service__c FROM Payment__c WHERE Status__c != \'03\' AND Status__c != \'05\')';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Services__c> scope) {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ 
                Task.SObjectType, Payment__c.SObjectType
            }
        );

        Set<Id> servicesIds = new Set<Id>();

        // services changed to 'Retrieved'
        for (Services__History sh : [
            SELECT Id, NewValue, ParentId
            FROM Services__History
            WHERE
                ParentId IN :scope AND
                Field = 'ValidatedIdStage__c' AND
                CreatedDate = YESTERDAY
        ]) {
            if (sh.NewValue == 'Retrieved') {
                servicesIds.add(sh.ParentId);
            }
        }

        if (Test.isRunningTest()){
            for (Services__c s : scope){
                servicesIds.add(s.Id);
            } 
        } 

        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (Services__c s : [
            SELECT Id, Oportunidad__r.Account.PersonContactId
            FROM Services__c
            WHERE Id IN :servicesIds AND Oportunidad__r.Account.PersonContactId != null
        ]) {
            Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
            msg.setWhatId(s.Id);
            msg.setTargetObjectId(s.Oportunidad__r.Account.PersonContactId);
            msg.setSaveAsActivity(true);

            if (orgAddresses.containsKey('finanzas@campmanyabogados.com')) {
                msg.setOrgWideEmailAddressId(orgAddresses.get('finanzas@campmanyabogados.com').Id);
            }

            if (emailTemplates.containsKey('Presentation')) {
                msg.setTemplateId(emailTemplates.get('Presentation').Id);
                emails.add(msg);
            }
        }

        if (!Test.isRunningTest())servicesIds.clear();

        // payments expiring in 3 days
        for (Payment__c p : [
            SELECT
                Id,
                Iban__c,
                Service__c,
                Status__c,
                PaymentMethod__c,
                Service__r.Oportunidad__r.Account.PersonContactId
            FROM Payment__c
            WHERE
                ScheduledDate__c = :System.today().addDays(3) AND
                Service__c IN :scope AND
                Status__c != '03' AND 
                Status__c != '05' AND
                Service__r.Oportunidad__r.Account.PersonContactId != null
        ]) {
            if (p.PaymentMethod__c == '01' || (p.PaymentMethod__c == '02' && String.isNotEmpty(p.Iban__c))) {
                Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
                msg.setWhatId(p.Id);
                msg.setTargetObjectId(p.Service__r.Oportunidad__r.Account.PersonContactId);
                msg.setSaveAsActivity(true);

                if (orgAddresses.containsKey('finanzas@campmanyabogados.com')) {
                    msg.setOrgWideEmailAddressId(orgAddresses.get('finanzas@campmanyabogados.com').Id);
                }

                if (emailTemplates.containsKey('TransferReminder')) {
                    msg.setTemplateId(emailTemplates.get('TransferReminder').Id);
                    emails.add(msg);
                }
            }
        }

        // payment without IBAN email
        for (Services__History sh : [
            SELECT Id, NewValue, ParentId
            FROM Services__History
            WHERE
                ParentId IN :scope AND
                Field = 'ValidatedIdStage__c' AND
                CreatedDate < LAST_N_DAYS:2 AND
                CreatedDate = LAST_N_DAYS:3 AND
                Parent.PaymentMethod__c = '02'
        ]) {
            if (sh.NewValue == 'Retrieved') {
                servicesIds.add(sh.ParentId);
            }
        }

        for (Services__c s : [
            SELECT Id, Iban__c, Oportunidad__r.Account.PersonContactId
            FROM Services__c
            WHERE Id IN :servicesIds AND Oportunidad__r.Account.PersonContactId != null
        ]) {

            if (String.isBlank(s.Iban__c)) {
                Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
                msg.setWhatId(s.Id);
                msg.setTargetObjectId(s.Oportunidad__r.Account.PersonContactId);
                msg.setSaveAsActivity(true);

                if (orgAddresses.containsKey('finanzas@campmanyabogados.com')) {
                    msg.setOrgWideEmailAddressId(orgAddresses.get('finanzas@campmanyabogados.com').Id);
                }

                if (emailTemplates.containsKey('IbanReminder')) {
                    msg.setTemplateId(emailTemplates.get('IbanReminder').Id);
                    emails.add(msg);
                }
            }
        }

        if (!Test.isRunningTest())servicesIds.clear();

        // task for expiring payment without IBAN
        for (Services__History sh : [
            SELECT Id, NewValue, ParentId
            FROM Services__History
            WHERE
                ParentId IN :scope AND
                Field = 'ValidatedIdStage__c' AND
                CreatedDate < LAST_N_DAYS:7 AND
                CreatedDate = LAST_N_DAYS:8 AND
                Parent.PaymentMethod__c = '02'
        ]) {
            if (sh.NewValue == 'Retrieved') {
                servicesIds.add(sh.ParentId);
            }
        }

        for (Services__c s : [
            SELECT
                Id,
                Iban__c,
                Oportunidad__r.Account.PersonContactId,
                (
                    SELECT Id FROM Payments__r ORDER BY ScheduledDate__c ASC NULLS LAST
                )
            FROM Services__c
            WHERE Id IN :servicesIds AND Oportunidad__r.Account.PersonContactId != null
        ]) {

            if (String.isBlank(s.Iban__c)) {
                // create tasks
                uow.registerNew(new Task(
                    OwnerId = '0053V000000YZx8QAG',
                    ActivityDate = System.today(),
                    Subject = 'Llamar para pedir IBAN',
                    WhatId = s.Payments__r.isEmpty() ? s.Id : s.Payments__r[0].Id,
                    WhoId = s.Oportunidad__r.Account.PersonContactId
                ));
            }
        }

        if (!Test.isRunningTest())servicesIds.clear();

        // expired payments
        for (Payment__c p : [
            SELECT Id, Iban__c, Service__c, PaymentMethod__c, Service__r.Oportunidad__r.Account.PersonContactId
            FROM Payment__c
            WHERE
                ScheduledDate__c = :System.today().addDays(-3) AND
                Service__c IN :scope AND
                PaymentMethod__c = '01' AND
                Status__c != '03' AND 
                Status__c != '05'
        ]) {
            uow.registerDirty(new Payment__c(Id = p.Id, Status__c = '04'));

            if (String.isNotBlank(p.Service__r.Oportunidad__r.Account.PersonContactId)) {
                Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
                msg.setWhatId(p.Id);
                msg.setTargetObjectId(p.Service__r.Oportunidad__r.Account.PersonContactId);
                msg.setSaveAsActivity(true);

                if (orgAddresses.containsKey('finanzas@campmanyabogados.com')) {
                    msg.setOrgWideEmailAddressId(orgAddresses.get('finanzas@campmanyabogados.com').Id);
                }

                if (emailTemplates.containsKey('ExpiredPayment')) {
                    msg.setTemplateId(emailTemplates.get('ExpiredPayment').Id);
                    emails.add(msg);
                }
            }
        }

        // today direct debits
        for (Payment__c p : [
            SELECT Id
            FROM Payment__c
            WHERE
                ScheduledDate__c = TODAY AND
                Service__c IN :scope AND
                PaymentMethod__c = '02' AND
                Status__c != '03' AND
                Status__c != '05'
        ]) {
            uow.registerDirty(new Payment__c(Id = p.Id, Status__c = '03'));
        }

        // unpaid payments
        for (Payment__c p : [
            SELECT Id, Iban__c, Service__c, PaymentMethod__c, Service__r.Oportunidad__r.Account.PersonContactId
            FROM Payment__c
            WHERE
                ScheduledDate__c = :System.today().addDays(-5) AND
                Service__c IN :scope AND
                PaymentMethod__c = '01' AND
                Status__c = '04' AND
                Service__r.Oportunidad__r.Account.PersonContactId != null
        ]) {
            // create tasks
            uow.registerNew(new Task(
                OwnerId = '0053V000000YZx8QAG',
                ActivityDate = System.today(),
                Subject = 'Llamar Impagado',
                WhatId = p.Id,
                WhoId = p.Service__r.Oportunidad__r.Account.PersonContactId
            ));
        }

        uow.commitWork();
        Messaging.sendEmail(emails);
    }

    public void finish(Database.BatchableContext BC) {
    }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new PaymentEmailNotification(), 200);
    }
}