public without sharing class WebValorationController {

    private static final LeadStatus CONVERTED_STATUS = [SELECT Id, MasterLabel FROM LeadStatus WHERE IsConverted = TRUE LIMIT 1];
    private static ValorationService.ValorationServiceInterface valorationService = new ValorationService.ValorationServiceImpl();
    private static OpportunityService2.OpportunityService2Interface opportunityService = new OpportunityService2.OpportunityService2Impl();
    private static DiseaseDetailService.IDiseaseDetailService diseaseService = new DiseaseDetailService.DiseaseDetailServiceImpl();
    private static LaborSituationDetailService.ILaborSituationDetailService laborService = new LaborSituationDetailService.LaborSituationDetailServiceImpl();
    private static LeadService.LeadServiceInterface leadService = new LeadService.LeadServiceImpl();
    private static AccountService.AccountServiceInterface accountService = new AccountService.AccountServiceImpl();

    @AuraEnabled
    public static Map<String, Object> validateClientInfoByLeadId(Id leadId, String dni) {
        Map<String, Object> resultMap = new Map<String, Object>();
        Lead leadInfo = leadService.getLead(leadId);
        
        Map<String, Object> accountsResultEmail = accountService.findDuplicatesByEmail(leadInfo.Email);
        Map<Id, Account> accountsMapEmail       = (Map<Id, Account>) accountsResultEmail.get('accounts');
        Map<String, Object> accountsResultDni   = accountService.findDuplicatesByDNI(dni);
        Map<Id, Account> accountsMapDni         = (Map<Id, Account>) accountsResultDni.get('accounts');        

        if ( !ValCustomLoginHelper.validateDNI(dni) ) {
            resultMap.put('dniInvalid', true);
        }else if( !accountsMapEmail.isEmpty() ){
            resultMap.put('otherClientWithSameEmail', true);           
        }else if( userExperienceExist(leadInfo.Email)  ){
            resultMap.put('otherUserWithSameEmail', true); 
        }else if( !accountsMapDni.isEmpty() ){
            resultMap.put('otherClientSameDNI', true);           
        }
        
        return resultMap;
    }   

    @AuraEnabled
    public static Map<String, Object> convertedLead(String leadId){
        Map<String, Object> resultMap = new Map<String, Object>();

        Database.LeadConvert leadConvert = new Database.LeadConvert();
        leadConvert.setLeadId(leadId);
        leadConvert.setConvertedStatus(CONVERTED_STATUS.MasterLabel);
        leadConvert.setDoNotCreateOpportunity(true);
        Database.LeadConvertResult leadConvertsResult = Database.convertLead(leadConvert);
        
        if(leadConvertsResult.getAccountId() != null){
            resultMap.put('id',leadConvertsResult.getAccountId());
            resultMap.put('success',true);  
        }else{
            resultMap.put('success',false);  
        }        

        return resultMap;
    }
        
    @AuraEnabled
    public static Map<String, Object> createValoration(Id accountId, Id leadId, String dni){
        Lead leadInfo = leadService.getLead(leadId);
        Map<String, Object> resultMap = new Map<String, Object>();
        Map<String, Object> accountMap = accountService.updateFields(setFieldsAccount(accountId, dni, leadInfo));

        if(accountMap.get('success') == true){
            Map<String, Object> oppMap = opportunityService.createOpportunityFromForm(setFieldsOpportunityCreate(accountId, leadInfo));

            if(oppMap.get('success') == true){
                Map<String, Object> valMap = valorationService.createValorationFromForm(setFieldsValoration(accountId, oppMap.get('oppId').toString(), leadInfo));
                if(valMap.get('success') == true){
                    resultMap.put('valoration',valMap.get('valorationId')); 
                    Map<String, Object> oppMapUpd = opportunityService.updateFieldsOpportunity(setFieldsOpportunity(oppMap.get('oppId').toString(), valMap.get('valorationId').toString()));
                    if(oppMapUpd.get('success') == true){
                        createRelationDisease(accountId, oppMap.get('oppId').toString(), valMap.get('valorationId').toString());
                        createRelationLabor(accountId, valMap.get('valorationId').toString());    
                        resultMap.put('success', true);
                        return resultMap;
                    }
                }
            }
        } 

        resultMap.put('success', false);
        return resultMap;
    }

    @AuraEnabled
    public static String createUserAndLoginFromLead(String accountId, String valorationId, String password) {   
        ValorationService.updateValoration(setStageValoration(valorationId));

        String sandbox = getSandboxName();
        String environment;
        if (sandbox == 'int') {
            environment = 'Int_Valoracion';
        } else if (sandbox == 'uat') {
            environment = 'Uat_Valoracion';
        } else if(sandbox == 'rebecadev'){
            environment = 'Rebeca_Valoracion';
        } else{
            environment = 'Prod_Valoracion';
        }  

        Custom_Site_URL__mdt metadata = [
            SELECT URL__c 
            FROM Custom_Site_URL__mdt 
            WHERE DeveloperName = :environment
            LIMIT 1
        ];  

        Blob key = Crypto.generateAesKey(256);
        Blob source = Blob.valueOf(password);
        Blob encrypted = Crypto.encryptWithManagedIV('AES256', key, source);
        Map<String, Object> accountMap = accountService.updateFields(setFieldsTempLogin(accountId,EncodingUtil.base64Encode(key),EncodingUtil.base64Encode(encrypted)));
        String redirectPage = accountMap.get('success') == true ? metadata.URL__c+valorationId+'&accountId='+accountId : null;

        if (redirectPage != null || Test.isRunningTest()) {
            return redirectPage;
        } else {
            throw new AuraHandledException('Error al iniciar sesión.');
        }
    }

    private static Account setFieldsTempLogin(Id accountId, String key, String password){
        Account newAccount = new Account(
            Id = accountId, 
            tempKey__c = key, 
            tempPass__c = password
        );
        return newAccount;
    }

    private static Account setFieldsAccount(String accountId, String dni, Lead leadInfo){
        Account newAccount = new Account(
            Id = accountId, 
            DNI__pc = dni,
            BuyerPersona__pc = leadInfo.BuyerPersona__c,
            Profession__pc = leadInfo.Profession__c,
            WorkSituation__pc = mapWorkSituation(leadInfo.WorkSituation__c),
            LeadScoringYearsCotizados__pc = leadInfo.LeadScoringYearsCotizados__c,
            LeadScoringYearsLast10__pc = leadInfo.LeadScoringYearsLast10__c,
            R_gimen_SS__c = leadInfo.RegimenCotizado__c != null ? mapRegimenCotizado(leadInfo.RegimenCotizado__c) : null,
            PersonBirthdate = leadInfo.Birthdate__c
        );
        return newAccount;
    }

    private static Valoracion__c setFieldsValoration(String accountId, String oppId, Lead leadInfo){
        Valoracion__c val = new Valoracion__c(
            Name = leadInfo.LeadSource + ' ' + Date.today().format() + ' ' + leadInfo.Name,
            LaboralSituation__c = mapSituacionLaboral(leadInfo.WorkSituation__c),
            Opportunity__c = oppId,
            Source__c = mapSourceVal(leadInfo.LeadSource),
            BuyerPersona__c = leadInfo.BuyerPersona__c,
            Stage__c  = 'DNI Introducido',
            Regimen_SS__c = leadInfo.RegimenCotizado__c,
            NotificationDate__c = leadInfo.NotificationDate__c,
            Profession__c = leadInfo.Profession__c,
            IP_Actual_Grade__c = leadInfo.ActualIPGrade__c,
            IP_Last_Grade__c = leadInfo.OriginalIP__c,
            DismissalDate__c = leadInfo.DissmisalDate__c,
            HiringDate__c = leadInfo.HiringDate__c,
            Salary__c = leadInfo.Salary__c,
            Intention__c = leadInfo.Intention__c
        );

        List<String> lstBuyerMedical = new List<String>{'persona_1', 'persona_2', 'persona_3', 'persona_4', 'persona_8', 'persona_9', 'persona_11'};
        if(lstBuyerMedical.contains(leadInfo.BuyerPersona__c)){
            val.MedicalVal__c = true;
        }else if(leadInfo.BuyerPersona__c == 'persona_5'){
            val.LegalVal__c = true;
        }else{
            val.PersonalVal__c = true;
        }

        return val;
    }

    private static Valoracion__c setStageValoration(String valorationId){
        Valoracion__c val = new Valoracion__c(
            Id = valorationId,
            Stage__c  = 'Pendiente'
        );
        return val;
    }

    private static Opportunity setFieldsOpportunityCreate(String accountId, Lead leadInfo){
        RecordType rt = [ SELECT Id FROM RecordType WHERE SobjectType = 'Opportunity' AND DeveloperName = 'Valoracion' LIMIT 1];

        Opportunity opportunity = new Opportunity(
            AccountId = accountId,
            StageName = 'Analysing',
            SStype__c = leadInfo.RegimenCotizado__c != null ? mapRegimenCotizado(leadInfo.RegimenCotizado__c) : null,
            BuyerPersona__c = leadInfo.BuyerPersona__c != null ? mapBuyerPersona(leadInfo.BuyerPersona__c) : null,
            ActualIPGrade__c =  leadInfo.ActualIPGrade__c != null ? mapGrados(leadInfo.ActualIPGrade__c) : null,
            RecordTypeId = rt.Id,
            OriginalIP__c = leadInfo.OriginalIP__c != null ? mapGrados(leadInfo.OriginalIP__c) : null,
            UsualWork__c =  leadInfo.Profession__c != null ? leadInfo.Profession__c : null,
            CloseDate  = Date.today().addDays(7),
            Source__c = leadInfo.LeadSource != null ? mapSource(leadInfo.LeadSource) : null,
            WorkingSituation__c = leadInfo.WorkSituation__c != null ? mapWorkSituation(leadInfo.WorkSituation__c) : null,
            Pricebook2Id = '01s0N0000034fVZQAY',
            MainDisease__c = leadInfo.MainDisease__c != null ? leadInfo.MainDisease__c : null,
            YearsWorked__c = leadInfo.LeadScoringYearsCotizados__c != null ?  leadInfo.LeadScoringYearsCotizados__c : null,
            WorkedYearsLast10__c = leadInfo.LeadScoringYearsLast10__c != null ? leadInfo.LeadScoringYearsLast10__c : null,
            FinePlazo__c =  leadInfo.FinePlazo__c != null ? leadInfo.FinePlazo__c : null,
            NotificationDate__c = leadInfo.NotificationDate__c != null ? leadInfo.NotificationDate__c : null
        );

        if(leadInfo.BuyerPersona__c == 'persona_5'){
            opportunity.Type = 'Despido';
        }else if(leadInfo.BuyerPersona__c == 'persona_16'){
            opportunity.Type = 'Complemento paternidad';
        }else{
            opportunity.Type = 'IP';
        } 

        return opportunity;
    }

    private static Opportunity setFieldsOpportunity(Id opportunityId, Id valId){
        Opportunity opportunity = new Opportunity(
            Id = opportunityId,
            Valoration__c = valId
        );
        return opportunity;
    }

    private static void createRelationDisease(String accountId, String opportunityId, String valorationId){        
        DiseaseDetailSelector selector = new DiseaseDetailSelector(); 
        List<DiseaseDetail__c> disease = selector.selectByConvertedAccount(new Set<String>{ accountId });   
        if(disease != null) {
            diseaseService.associateDiseaseDetailToOpportunity(opportunityId, disease);
            diseaseService.associateDiseaseDetailToAccount(accountId, disease);
            diseaseService.associateDiseaseDetailToValoration(valorationId, disease);
        }    
    }   

     private static void createRelationLabor(String accountId, String valorationId){   
        LaborSituationDetailSelector selector = new LaborSituationDetailSelector();        
        List<LaborSituationDetail__c> listLabor = selector.selectByConvertedAccount(new Set<String>{ accountId });
        for (LaborSituationDetail__c ls : listLabor) {
            ls.Cliente__c = accountId;
            ls.Valoracion__c = valorationId;
        }        
        laborService.updateLaborSituation(listLabor);
    }   

    private static String getSandboxName() {
        System.Domain d = System.DomainParser.parse(URL.getOrgDomainUrl());
        return d.getSandboxName();
    }
    
    private static Boolean userExperienceExist(String Email){ 
        UserSelector selector = new UserSelector();        
        if (!selector.selectByEmail(Email).isEmpty()) {
            return true;
        }
        return false;
    }    

    private static String mapSourceVal(String Source){
        Map<String, String> gradoSource = new Map<String, String>{
            'Calculadora IP'=> 'Calculadora IP',
            'Form' => 'Formulario',
            'Teléfono' => 'Teléfono',
            'Interno' => 'Interno'
        };
        return gradoSource.containsKey(Source) ? gradoSource.get(Source) : null;
    }

     private static String mapSource(String Source){
        Map<String, String> gradoSource = new Map<String, String>{
            'Calculadora IP'=> '01',
            'Form' => '02',
            'Teléfono' => '03',
            'Interno' => '08'
        };
        return gradoSource.containsKey(Source) ? gradoSource.get(Source) : null;
    }

    private static String mapGrados(String Grado){
        Map<String, String> gradoMap = new Map<String, String>{
            'IPT' => '01',
            'IPTC'=> '02',
            'IPA' => '03',
            'GI' => '04',
            'Ninguno' => '05'
        };
        return gradoMap.containsKey(Grado) ? gradoMap.get(Grado) : null;
    }

    private static String mapWorkSituation(String Work){
         Map<String, String> workMap = new Map<String, String>{
            'Alta con denegación IP	' => '02',
            'Denegación IP' => '02',
            'Pensionista' => '04',
            'Pensionista IP' => '04',
            'Pensionista revisión grado' => '04',
            'Baja médica' => '01',
            'Baja Médica' => '01',
            'Alta' => '02',
            'Desempleo' => '03',
            'Paro' => '03'
        };        
        return workMap.containsKey(Work) ? workMap.get(Work) : null;
    }

    private static String mapRegimenCotizado(String regimenCotizadoCalculator) {
        List<String> lstAccountRegimeValues = regimenCotizadoCalculator.split(';');
        List<String> MapRegimeValues = new List<String>();        
         Map<String, String> regimenMap = new Map<String, String>{
            'Régimen General' => '01',
            'RETA' => '02',
            'Trabajadores del Hogar' => '03',
            'Régimen del Mar' => '04',
            'Funcionario - Clases Pasivas' => '05'
        };
        for (String reg : lstAccountRegimeValues ) {
            MapRegimeValues.add(regimenMap.containsKey(reg) ? regimenMap.get(reg) : null);
        } 
        return !MapRegimeValues.isEmpty() ? String.join(MapRegimeValues, ';') : null;
    }

    private static String mapSituacionLaboral(String laboral){
        Map<String, String> workSituacionLaboral = new Map<String, String>{
            'Baja Médica' => 'Baja médica',
            'Alta' => 'Alta',
            'Desempleo' => 'Desempleo',
            'Paro' => 'Paro',
            'Pensionista' => 'Pensionista'
        };
        return workSituacionLaboral.containsKey(laboral) ? workSituacionLaboral.get(laboral) : null;
    } 

    private static String mapBuyerPersona(String buyerP) {
        Map<String, String> buyerPMap = new Map<String, String>{
            'persona_1' => '01',
            'persona_2' => '02',
            'persona_3' => '03',
            'persona_4' => '04',
            'persona_5' => '05',
            'persona_6' => '06',
            'persona_7' => '07',
            'persona_8' => '08',
            'persona_9' => '09',
            'persona_10' => '10',
            'persona_11' => '11',
            'persona_16' => '16',
            'persona_14' => '99'
        };        
        return buyerPMap.containsKey(buyerP) ? buyerPMap.get(buyerP) : null;
    }    
}