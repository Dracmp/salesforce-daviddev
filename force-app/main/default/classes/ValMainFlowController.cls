public with sharing class ValMainFlowController {

    @AuraEnabled
    public static Id getUserValoracion() {
        Id userId = UserInfo.getUserId();
        Id acctId;

        try {
            acctId = [
                SELECT Contact.AccountId
                FROM User
                WHERE Id = :userId AND ContactId != null
                LIMIT 1
            ].Contact.AccountId;
        } catch (Exception e) {
            throw new AuraHandledException('El usuario no tiene Contact asociado a su User.');
        }

        if (acctId == null) {
            throw new AuraHandledException('No se encontró una cuenta asociada al usuario.');
        }

        List<Valoracion__c> valoraciones = [
            SELECT Id
            FROM Valoracion__c
            WHERE Opportunity__r.AccountId = :acctId
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        if (!valoraciones.isEmpty()) {
            return valoraciones[0].Id;
        } else {
            throw new AuraHandledException('No se encontró ninguna valoración asociada a tu cuenta.');
        }
    }

    @AuraEnabled
    public static String getBuyerPersona(Id valoracionId) {
        Valoracion__c val = [
            SELECT BuyerPersona__c
            FROM Valoracion__c
            WHERE Id = :valoracionId
            LIMIT 1
        ];
        return val.BuyerPersona__c;
    }

    @AuraEnabled
    public static Account getAccountData(Id valoracionId) {
        Valoracion__c val = [
            SELECT Opportunity__r.Account.Id,
                   Opportunity__r.Account.FirstName,
                   Opportunity__r.Account.LastName,
                   Opportunity__r.Account.PersonBirthdate,
                   Opportunity__r.Account.DNI__pc
            FROM Valoracion__c
            WHERE Id = :valoracionId
            LIMIT 1
        ];
        
        return val.Opportunity__r.Account;
    }

    @AuraEnabled
    public static List<ValAttachmentFile> getAttachmentsByBuyerPersona(Id valoracionId) {
        return ValDocumentsHelper.getDocumentsForValoracion(valoracionId);
    }

    @AuraEnabled(cacheable=true)
    public static Pension__c getPensionForValoracion(Id valoracionId) {
        List<Pension__c> results = [
            SELECT Id, Base_Reguladora__c, 
            Ganancia_GI__c, 
            Ganancia_IPA__c, 
            Ganancia_IPT__c, 
            Pension_GI__c, 
            Pension_IPA__c, 
            Pension_IPT__c
            FROM Pension__c
            WHERE Valoracion__c = :valoracionId
            LIMIT 1
        ];
        if (results.isEmpty()) {
            return null; 
        }
        return results[0];
    }

    @AuraEnabled(cacheable=true)
    public static LaborSituationDetail__c getLaborSituationDetailForValoracion(Id valoracionId) {
        List<LaborSituationDetail__c> results = [
            SELECT Id, Type__c, InitialDate__c, ProbablyDate__c, Contingencia__c
            FROM LaborSituationDetail__c
            WHERE Valoracion__c = :valoracionId
            LIMIT 1
        ];
        if (results.isEmpty()) {
            return null; 
        }
        return results[0];
    }

@AuraEnabled(cacheable=true)
public static Valoracion__c getValoracionData(Id valoracionId) {
    if (valoracionId == null) {
        throw new AuraHandledException('ID nulo: no se proporcionó ningún Id de valoración.');
    }

    try {
        List<Valoracion__c> records = [
            SELECT Id,
                PersonalVal__c,
                LegalVal__c,
                MedicalVal__c,
                Stage__c,
                ValorationViability__c,
                ResultsBenefits__c,
                ResultsExplanation__c,
                ResultsMessage__c,
                ResultsNextSteps__c,
                ResultsSent__c,
                Owner.FirstName,
                Owner.LastName,
                Owner.Name,
                ExpectedPension__c,
                ExpectedGrade__c,
                DismissalCompensation__c,
                DismissalResult__c,
                InsuranceAmount__c,
                Arrears__c,
                IncreasedPension__c
            FROM Valoracion__c
            WHERE Id = :valoracionId
            LIMIT 1
        ];

        if (records.isEmpty()) {
            throw new AuraHandledException('Error al obtener la valoración: no existe el ID proporcionado.');
        }

        return records[0];

    } catch (Exception e) {
        throw new AuraHandledException('Error al obtener la valoración: ' + e.getMessage());
    }
}


    @AuraEnabled(cacheable=true)
    public static String getIntention(Id valoracionId) {
    Valoracion__c val = [SELECT Intention__c FROM Valoracion__c WHERE Id = :valoracionId LIMIT 1];
    return val.Intention__c;
    }

}