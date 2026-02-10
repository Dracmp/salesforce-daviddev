public without sharing class ExternalFormService {

    @AuraEnabled
    public static Id createValoracion(Valoracion__c record){
        record.Source__c = 'Formulario';
        insert record;
        return record.Id;
    }

    @AuraEnabled
    public static void updateValoracion(Valoracion__c record) {
        try {
            update record;
        } catch (Exception e) {
            throw new AuraHandledException('Error al actualizar la valoración: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static Id createLabour(LaborSituationDetail__c record){

        insert record;
        return record.Id;
    }
    
    @AuraEnabled
    public static Id checkValoration(Id accountId, String Type){

        if(accountId==null) {
            return null;
        }    
        
        List<Opportunity> opportunity = new List<Opportunity>(
            [
                SELECT Id, Valoration__c
                FROM Opportunity
                WHERE IsClosed = false AND
                Type = : Type AND 
                AccountId = :accountId LIMIT 1
            ]);

        if(!opportunity.isEmpty()){   

            if(Type == 'IP'){
                List<DiseaseDetail__c> disease =  new List<DiseaseDetail__c>(
                    [
                        SELECT Valoracion__c
                        FROM DiseaseDetail__c
                        WHERE Valoracion__c != null AND Opportunity__c = :opportunity[0].Id LIMIT 1
                    ]);  
    
                if(!disease.isEmpty()){
                    return disease[0].Valoracion__c;    
                }else{
                    return null;
                }
            }else{
                if(opportunity[0].Valoration__c != null){
                    return opportunity[0].Valoration__c;    
                }else{
                    return null;
                }
            }           
            
        }else{
            return null;
        }          
        
    }

    @AuraEnabled
    public static Id checkAccount(Account record) {

        List<Account> account = new List<Account>([
            SELECT Id
            FROM Account
            WHERE PersonEmail = :record.PersonEmail OR Phone LIKE :('%' + record.Phone + '%')
            ORDER by CreatedDate DESC LIMIT 1
        ]);

        if (!account.isEmpty()) {           
            return account[0].Id;
        }

        return null;
    }

    @AuraEnabled
    public static Id createAccount(Account record) {
        record.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('PersonAccount')
            .getRecordTypeId();

        Map<Id, Account> duplicates = new Map<Id, Account>(findDuplicates(record));

        if (duplicates.isEmpty()) {
            //record.LeadStatus__pc = '[MQL] - No contactado';
            record.LifecycleStageHubspot__pc = 'marketingqualifiedlead';
            if (String.isBlank(record.Origen_de_la_oportunidad__pc)) {
                record.Origen_de_la_oportunidad__pc = 'Web';
            }
            insert record;
            return record.Id;
        }

        List<Account> accounts = new List<Account>([
            SELECT Id, LifecycleStageHubspot__pc, PersonEmail, Origen_de_la_oportunidad__pc
            FROM Account
            WHERE Id IN :duplicates.keySet()
            ORDER BY CreatedDate DESC, PersonEmail ASC NULLS LAST
        ]);

        Account duplicate;

        for (Account a : accounts) {
            if (a.PersonEmail == record.PersonEmail) {
                duplicate = a;
            }
        }

        if (duplicate == null) {
            duplicate = accounts[0];
        }

        record.Id = duplicate.Id;

        if (String.isNotBlank(duplicate.Origen_de_la_oportunidad__pc)) {
            record.Origen_de_la_oportunidad__pc = duplicate.Origen_de_la_oportunidad__pc;
        }

        if (duplicate.LifecycleStageHubspot__pc != 'customer') {
            //record.LeadStatus__pc = '[MQL] - No contactado';
            record.LifecycleStageHubspot__pc = 'marketingqualifiedlead';
            record.Origen_de_la_oportunidad__pc = 'Web';
        }
        update record;

        return record.Id;
    }

    public static List<Account> findDuplicates(Account record) {
        List<Account> result = new List<Account>();

        List<Datacloud.FindDuplicatesResult> duplicates = Datacloud.FindDuplicates.findDuplicates(
            new List<Account>{ record }
        );

        if (duplicates.isEmpty()) {
            return result;
        }

        for (Datacloud.FindDuplicatesResult fdr : duplicates) {
            for (Datacloud.DuplicateResult dr : fdr.getDuplicateResults()) {
                for (Datacloud.MatchResult mr : dr.getMatchResults()) {
                    for (Datacloud.MatchRecord rec : mr.getMatchRecords()) {
                        result.add((Account) rec.getRecord());
                    }
                }
            }
        }

        return result;
    }

    @AuraEnabled
    public static NeutrinoApiService.EmailValidationResponse validateEmail(String email) {
        return NeutrinoApiService.validateEmail(email);
    }

    @AuraEnabled
    public static NeutrinoApiService.PhoneValidationResponse validatePhone(String phone) {
        return NeutrinoApiService.validatePhone(phone, 'ES');
    }

    @AuraEnabled
    public static User getAsesor(Id accountId) {
        User asesor = new User();

        if (String.isBlank(accountId)) {
            return asesor;
        }

        List<Account> accounts = new List<Account>(
            [
                SELECT Owner.FirstName, Owner.LastName, Owner.Phone, Owner.Email
                FROM Account
                WHERE Id = :accountId
            ]
        );

        if (accounts.isEmpty()) {
            return asesor;
        }

        asesor.FirstName = accounts[0].Owner.FirstName;
        asesor.LastName = accounts[0].Owner.LastName;
        asesor.Email = accounts[0].Owner.Email;
        asesor.Phone = accounts[0].Owner.Phone;
        asesor.InBusinessHours__c = false;

        List<BusinessHours> hours = new List<BusinessHours>([SELECT Id FROM BusinessHours WHERE Name = 'Default']);

        if (hours.isEmpty()) {
            return asesor;
        }

        if (BusinessHours.isWithin(hours[0].Id, System.now())) {
            asesor.InBusinessHours__c = true;
        }

        return asesor;
    }

    @AuraEnabled
    public static void updateAccountFields(Id accountId, String cadence, String callPreference) {
        update new Account(Id = accountId, /*CallPreference__pc = callPreference,*/ HVS_automate__pc = cadence);
    }

    @AuraEnabled
    public static void updateAccount(Account record) {
        update record;
    }

    @AuraEnabled
    public static void updateOpportunityValoration(Id opportunityId, Id valorationId) {
        update new Opportunity(Id = opportunityId, Valoration__c = valorationId);        
    }

    @AuraEnabled
    public static Id upsertOpportunity(Opportunity record) {
        Map<String, Schema.RecordTypeInfo> recordTypes = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName();

        switch on record.BuyerPersona__c {
            when null {
                record.RecordTypeId = recordTypes.get('Direct').getRecordTypeId();
            }

            when else {
                record.RecordTypeId = recordTypes.get('Valoracion').getRecordTypeId();
            }
        }

        record.CloseDate = record.FinePlazo__c == null ? System.today().addDays(7) : record.FinePlazo__c.addDays(-1);
        record.StageName = 'Prospecting';
        record.Type = 'Premium';

        if (String.isEmpty(record.Source__c)) {
            record.Source__c = '02';
        }

        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT Id
            FROM Opportunity
            WHERE
                //BuyerPersona__c = :record.BuyerPersona__c AND / Se quita con la release de Valoraciones para permitir solo una Oportunidad activa
                IsClosed = false AND
                RecordTypeId = :record.RecordTypeId AND
                AccountId = :record.AccountId
        ]);

        if (!opportunities.isEmpty()) {
            record.Id = opportunities[0].Id;
        }

        upsert record;
        return record.Id;
    }

    @AuraEnabled
    public static void insertOpportunityPremiumProducts(Id opportunityId, String priceId){
        if (String.isBlank(opportunityId) || String.isBlank(priceId)) {
            return;
        }

        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT Id, (
                SELECT Id
                FROM OpportunityLineItems
            )
            FROM Opportunity
            WHERE Id = :opportunityId
        ]);

        List<PricebookEntry> pricebookEntries = new List<PricebookEntry>([
            SELECT Id, UnitPrice
            FROM PricebookEntry
            WHERE StripePriceId__c = :priceId
        ]);

        if (opportunities.isEmpty() || pricebookEntries.isEmpty()) {
            return;
        }

        if (!opportunities[0].OpportunityLineItems.isEmpty()) {
            return;
        }

        insert new OpportunityLineItem(
            OpportunityId = opportunityId,
            PricebookEntryId = pricebookEntries[0].Id,
            UnitPrice = pricebookEntries[0].UnitPrice,
            Quantity = 1
        );
    }

    @AuraEnabled
    public static User getOpportunityOwner(Opportunity record, String mode) {
        switch on mode {
            when 'G1' {
                OpportunityService.roundRobinG1(new List<Opportunity>{record});
            }
            when else {
                OpportunityService.roundRobin(new List<Opportunity>{record});
            }
        }

        update record;

        User asesor = new User();

        List<User> users = new List<User>([
            SELECT Id, FirstName, LastName, Email, Phone
            FROM User
            WHERE Id = :record.OwnerId
        ]);

        if (users.isEmpty()) {
            return asesor;
        }

        asesor = users[0];

        asesor.InBusinessHours__c = false;

        List<BusinessHours> hours = new List<BusinessHours>([SELECT Id FROM BusinessHours WHERE Name = 'Default']);

        if (hours.isEmpty()) {
            return asesor;
        }

        if (BusinessHours.isWithin(hours[0].Id, System.now())) {
            asesor.InBusinessHours__c = true;
        }

        return asesor;
    }

    @AuraEnabled
    public static Id fireRoundRobin(Opportunity record, String mode){
        switch on mode {
            when 'G1' {
                OpportunityService.roundRobinG1(new List<Opportunity>{record});
            }
            when else {
                OpportunityService.roundRobin(new List<Opportunity>{record});
            }
        }
        return record.OwnerId;
    }

    @AuraEnabled
    public static void enrollToCadence(Id opportunityId) {
        EnrollTargetIntoSalesCadenceService.enrollOpportunities(new Set<Id>{opportunityId});
    }

    @AuraEnabled
    public static Id createExternalFormLog(ExternalFormLog__c record) {
        insert record;
        return record.Id;
    }

    @AuraEnabled
    public static Id createExternalFormSave(ExternalFormSave__c record) {
        insert record;
        return record.Id;
    }

    @AuraEnabled
    public static void updateExternalFormLog(Id accountId, Id externalFormLogId) {
        update new ExternalFormLog__c(Id = externalFormLogId, AccountId__c = accountId);
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, String> getProvinces() {
        Map<String, String> result = new Map<String, String>();
        for (Schema.PicklistEntry e : Contact.Province__c.getDescribe().getPickListValues()) {
            result.put(e.getValue(), e.getLabel());
        }
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static Date addWorkingDays(String province, Date startDate, Integer daysToAdd) {
        if (daysToAdd == null) {
            return null;
        }

        String autonomousCommunity = null;

        autonomousCommunity = GeoService.getAutonomousCommunity(province);

        return WorkingDaysService.addWorkingDays(autonomousCommunity, startDate == null ? System.today() : startDate, daysToAdd);
    }

    @AuraEnabled(cacheable=true)
    public static Integer daysBetween(Date startDate, Date endDate) {
        if (startDate == null || endDate == null) {
            return null;
        }

        return Math.abs((startDate.daysBetween(endDate)));
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, String> getPresentationPlaces(){
        Map<String, String> result = new Map<String, String>();

        for (ConciliationSubmitPlace__mdt md :ConciliationSubmitPlace__mdt.getAll().values()) {
          result.put(md.CodigoIne__c, md.Place__c);
        }

        return result;
    }

    @AuraEnabled
    public static Boolean isDuplicateUser(String email) {
        if(String.isBlank(email)) {
            return null;
        }

        List<User> users = new List<User>([
            SELECT Id FROM User WHERE Username = :email AND IsActive = true
        ]);

        return !users.isEmpty();
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, RecordType> getOpportunityRecordTypes() {
        Map<String, RecordType> result = new Map<String, RecordType>();
        for(RecordType rt : [SELECT Id, DeveloperName FROM RecordType WHERE SobjectType = 'Opportunity']) {
            result.put(rt.DeveloperName, rt);
        }
        return result;
    }

    @AuraEnabled
    public static List<ActionCadenceTracker> getOpportunityCadences(Id opportunityId){
        if (String.isBlank(opportunityId)) {
            return new List<ActionCadenceTracker>();
        }

        return new List<ActionCadenceTracker>([
            SELECT Id FROM ActionCadenceTracker WHERE RelatedToId = :opportunityId
        ]);
    }
}