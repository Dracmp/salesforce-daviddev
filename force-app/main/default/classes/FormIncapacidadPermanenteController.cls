public without sharing class FormIncapacidadPermanenteController { 
    
    private static LeadService.LeadServiceInterface leadService = new LeadService.LeadServiceImpl();
    private static LaborSituationDetailService.ILaborSituationDetailService laborSituationService = new LaborSituationDetailService.LaborSituationDetailServiceImpl();
    private static ValorationService.ValorationServiceInterface valorationService = new ValorationService.ValorationServiceImpl();
    private static OpportunityService2.OpportunityService2Interface oportunityService = new OpportunityService2.OpportunityService2Impl();
    private static AccountService.AccountServiceInterface accountService = new AccountService.AccountServiceImpl();
    
    @AuraEnabled(cacheable=true)
    public static Date addWorkingDays(String province, Date startDate, Integer daysToAdd) {
        if (daysToAdd == null) {
            return null;
        }
        String autonomousCommunity = null;
        autonomousCommunity = GeoService.getAutonomousCommunity(province);
        return WorkingDaysService.addWorkingDays(autonomousCommunity, startDate == null ? System.today() : startDate, daysToAdd);
    }

    @AuraEnabled
    public static Map<String, Object> updateLead(String formWeb){
        Map<String, Object> formularioMap = (Map<String, Object>)JSON.deserializeUntyped(formWeb);

        Lead lead = new Lead(
            Id = formularioMap.get('leadId').toString(),
            LeadScoringYearsCotizados__c = formularioMap.get('AnyosCotizados')!=null ? Decimal.valueOf(formularioMap.get('AnyosCotizados').toString()) : null,
            LeadScoringYearsLast10__c = formularioMap.get('AnyosCotizadosUltimosDiez')!=null ? Decimal.valueOf(formularioMap.get('AnyosCotizadosUltimosDiez').toString()) : null,
            Profession__c = formularioMap.get('Profession')!=null ? formularioMap.get('Profession').toString() : null, 
            WorkSituation__c = formularioMap.get('SituacionLaboral')!=null ? formularioMap.get('SituacionLaboral').toString() : null,
            RegimenCotizado__c = formularioMap.get('RegimenCotizado')!=null ? formularioMap.get('RegimenCotizado').toString() : null,
            MainDisease__c = formularioMap.get('mainDiseaseLabel')!=null ? formularioMap.get('mainDiseaseLabel').toString() : null,
            Intention__c = formularioMap.get('Intention') != null ? formularioMap.get('Intention').toString() : null,
            FinePlazo__c = formularioMap.get('Plazo') != null ? Date.valueOf(formularioMap.get('Plazo').toString()) : null,
            NotificationDate__c = formularioMap.get('FechaNotificacion') != null ? Date.valueOf(formularioMap.get('FechaNotificacion').toString()) : null,
            FechaBajaMedica__c = formularioMap.get('FechaBajaMedica') != null ? Date.valueOf(formularioMap.get('FechaBajaMedica').toString()) : null,
            ActualIPGrade__c = formularioMap.get('ActualIPGrade') != null ? mapGradosLead(formularioMap.get('ActualIPGrade').toString()) : null,
            OriginalIP__c = formularioMap.get('OriginalIPGrade') != null ? mapGradosLead(formularioMap.get('OriginalIPGrade').toString()) : null,
            HasMedicalReports__c = formularioMap.get('HasMedicalReports') != null ? Boolean.ValueOf(formularioMap.get('HasMedicalReports')) : false,
            HasLawyer__c = formularioMap.get('HasLawyer') != null ? Boolean.ValueOf(formularioMap.get('HasLawyer')) : false,
            HasMedicalTribunalDate__c = formularioMap.get('HasMedicalTribunalDate') != null ? Boolean.ValueOf(formularioMap.get('HasMedicalTribunalDate')) : false,
            HasRequestedIP__c = formularioMap.get('HasRequestedIP') != null ? Boolean.ValueOf(formularioMap.get('HasRequestedIP')) : false,
            IsQualified__c = formularioMap.get('Cualifica') != null ? Boolean.ValueOf(formularioMap.get('Cualifica')) : false,
            Segments__c = formularioMap.get('Segmento')!=null ? formularioMap.get('Segmento').toString() : null,
            Rating = formularioMap.get('Rating')!=null ? formularioMap.get('Rating').toString() : null
        );
        
        return leadService.updateLead(lead);
    }

    @AuraEnabled
    public static Map<String, Object> createLabor(LaborSituationDetail__c record){
        return laborSituationService.createLaborSituationFromOppForm(record);        
    }

    @AuraEnabled
    public static Map<String, Object> createValoracion(Valoracion__c record){
        List<String> lstBuyerMedical = new List<String>{'persona_1', 'persona_2', 'persona_3', 'persona_4', 'persona_8', 'persona_9', 'persona_11'};
        if(lstBuyerMedical.contains(record.BuyerPersona__c)){
            record.MedicalVal__c = true;
        }else if(record.BuyerPersona__c == 'persona_5'){
            record.LegalVal__c = true;
        }else{
            record.PersonalVal__c = true;
        }

        return valorationService.createValorationFromForm(record);
    }

    @AuraEnabled
    public static Id checkValoration(Id accountId, String Type){

        if(accountId==null) return null;        
        
        List<Opportunity> opportunity = new List<Opportunity>(
            [
                SELECT Id, Valoration__c
                FROM Opportunity
                WHERE IsClosed = false AND
                Type = : Type AND 
                AccountId = :accountId LIMIT 1
            ]);

        if(!opportunity.isEmpty()){             
            return opportunity[0].Valoration__c;               
        }else{
            return null;
        }                  
    }

    @AuraEnabled
    public static Id checkAccount(Account record) { 
        Map<String, Object> accountResultPhone = accountService.findDuplicatesByPhone(record.Phone);
        Map<Id, Account> accountMapPhone = (Map<Id, Account>) accountResultPhone.get('accounts');
        if (!accountMapPhone.isEmpty()) return accountMapPhone.keySet().iterator().next(); 
        
        Map<String, Object> accountResultEmail = accountService.findDuplicatesByEmail(record.PersonEmail);
        Map<Id, Account> accountMapEmail = (Map<Id, Account>) accountResultEmail.get('accounts');        
        if (!accountMapEmail.isEmpty()) return accountMapEmail.keySet().iterator().next();

        return null;
    }

    @AuraEnabled
    public static void updateOpportunityValoration(Id opportunityId, Id valorationId) {
        oportunityService.updateFieldsOpportunity(new Opportunity(Id = opportunityId, Valoration__c = valorationId));
    }

    @AuraEnabled
    public static void updateAccountValoration(Id accountId, String phone) {
        Account accountFields = accountService.getFieldsAccountById(accountId);
        if(String.isBlank(accountFields.Phone)) accountService.updateFields(new Account(Id = accountId, Phone = phone));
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
                record.BuyerPersona__c = mapBuyerPersona(record.BuyerPersona__c);
            }
        }

        record.CloseDate = record.FinePlazo__c == null ? System.today().addDays(7) : record.FinePlazo__c.addDays(-1);
        record.StageName = 'Prospecting';

        if (String.isEmpty(record.Source__c)) {
            record.Source__c = '02';
        }

        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT Id
            FROM Opportunity
            WHERE
                IsClosed = false AND
                RecordTypeId = :record.RecordTypeId AND
                AccountId = :record.AccountId
        ]);

        if (!opportunities.isEmpty()) {
            oportunityService.updateFieldsOpportunity(record);
            return opportunities[0].Id;
        }else{
            Map<String, Object> oppMap = oportunityService.createOpportunityFromForm(record);
            return String.valueOf(oppMap.get('oppId'));
        }
    }

    @AuraEnabled
    public static String redirectPageLead(String leadId) {   

        String sandbox = getSandboxName();
        String environment;
        if (sandbox == 'int') {
            environment = 'Int_Lead';
        } else if (sandbox == 'uat') {
            environment = 'Uat_Lead';
        } else if(sandbox == 'rebecadev'){
            environment = 'Rebeca_Lead';
        } else{
            environment = 'Prod_Lead';
        }  

        Custom_Site_URL__mdt metadata = [
            SELECT URL__c 
            FROM Custom_Site_URL__mdt 
            WHERE DeveloperName = :environment
            LIMIT 1
        ];  

        String redirectPage = metadata.URL__c+leadId;

        if (redirectPage != null || Test.isRunningTest()) {
            return redirectPage;
        } else {
            throw new AuraHandledException('Error al redirect redirectPageLead.');
        }
    }
    
    private static String getSandboxName() {
        System.Domain d = System.DomainParser.parse(URL.getOrgDomainUrl());
        return d.getSandboxName();
    }
    
    private static String mapGradosLead(String Grado){
        Map<String, String> gradoMap = new Map<String, String>{
            '01' => 'IPT',
            '02' => 'IPTC',
            '03' => 'IPA',
            '04' => 'GI',
            '05' => 'Ninguno'
        };
        return gradoMap.containsKey(Grado) ? gradoMap.get(Grado) : null;
    }

    private static String mapBuyerPersona(String buyerP) {
        Map<String, String> buyerPMap = new Map<String, String>{
            'persona_1'  => '01',
            'persona_2'  => '02',
            'persona_3'  => '03',
            'persona_4'  => '04',
            'persona_5'  => '05',
            'persona_6'  => '06',
            'persona_7'  => '07',
            'persona_8'  => '08',
            'persona_9'  => '09',
            'persona_10' => '10',
            'persona_11' => '11',
            'persona_16' => '16',
            'persona_14' => '99'
        };        
        return buyerPMap.containsKey(buyerP) ? buyerPMap.get(buyerP) : null;
    }  
}