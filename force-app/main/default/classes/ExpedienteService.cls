public without sharing class ExpedienteService {
    private static final Map<String, Object> templates = new Map<String, Object>();

    static {
        for (CaseRecordTemplate__mdt md : [
            SELECT
                Id,
                toLabel(Fase__c),
                toLabel(OpportunityRecordTypeApiName__c),
                Genero__c,
                TemplateCode__c,
                TemplateLabel__c,
                TemplateId__c
            FROM CaseRecordTemplate__mdt
        ]) {
            if (templates.containsKey(md.Fase__c)) {
                Map<String, Object> fase = (Map<String, Object>) templates.get(md.Fase__c);
                if (fase.containsKey(md.TemplateCode__c)) {
                    Map<String, Object> code = (Map<String, Object>) fase.get(md.TemplateCode__c);
                    if (code.containsKey(md.OpportunityRecordTypeApiName__c)) {
                        Map<String, CaseRecordTemplate__mdt> oppRecType = (Map<String, CaseRecordTemplate__mdt>) code.get(
                            md.OpportunityRecordTypeApiName__c
                        );
                        oppRecType.put(md.Genero__c, md);
                    } else {
                        code.put(
                            md.OpportunityRecordTypeApiName__c,
                            new Map<String, CaseRecordTemplate__mdt>{ md.Genero__c => md }
                        );
                    }
                } else {
                    fase.put(
                        md.TemplateCode__c,
                        new Map<String, Object>{
                            md.OpportunityRecordTypeApiName__c => new Map<String, CaseRecordTemplate__mdt>{
                                md.Genero__c => md
                            }
                        }
                    );
                }
            } else {
                templates.put(
                    md.Fase__c,
                    new Map<String, Object>{
                        md.TemplateCode__c => new Map<String, Object>{
                            md.OpportunityRecordTypeApiName__c => new Map<String, CaseRecordTemplate__mdt>{
                                md.Genero__c => md
                            }
                        }
                    }
                );
            }
        }
    }

    public static void setWonLostFlags(List<CaseRecord__c> expedientes) {
        for (CaseRecord__c e : expedientes) {
            if (e.SentenceNotificationDate__c != null) {
                switch on e.SentenceType__c {
                    when 'Sentencia estimatoria', 'Sentencia estima parcialmente' {
                        e.Won__c = true;
                        e.Lost__c = false;
                    }
                    when else {
                        e.Won__c = false;
                        e.Lost__c = true;
                    }
                }
            }
            if (e.TSJNotificationDate__c != null) {
                switch on e.TSJSentenceResult__c {
                    when 'Estima', 'Estima parcialmente' {
                        e.Won__c = true;
                        e.Lost__c = false;
                    }
                }
            }
        }
    }

    public static void copyIdToExternalId(List<CaseRecord__c> expedientes) {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ CaseRecord__c.SObjectType }
        );

        for (CaseRecord__c e : expedientes) {
            uow.registerDirty(new CaseRecord__c(Id = e.Id, ExternalID__c = e.Id));
        }

        uow.commitWork();
    }

    public static void setAccountLastCaseRecordId(List<CaseRecord__c> expedientes) {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(new List<Schema.SObjectType>{ Account.SObjectType });

        for (CaseRecord__c e : expedientes) {
            if (String.isBlank(e.Cliente__c)) {
                continue;
            }

            uow.registerDirty(new Account(Id = e.Cliente__c, LastCaseFileIdAux__pc = e.Id));
        }

        uow.commitWork();
    }

    @AuraEnabled
    public static List<CaseRecord__c> getOpenCaseRecords(Id accountId) {
        if (String.isBlank(accountId)) {
            return new List<CaseRecord__c>();
        }

        return new List<CaseRecord__c>(
            [
                SELECT Id
                FROM CaseRecord__c
                WHERE Situation__c = 'Vivo' AND Opportunity__r.AccountId = :accountId
            ]
        );
    }
}