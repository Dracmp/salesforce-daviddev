public without sharing class WebCalculatorIpController {

    private static LaborSituationDetailService.ILaborSituationDetailService laborSituationDetailService = new LaborSituationDetailService.LaborSituationDetailServiceImpl();
    private static AccountService.AccountServiceInterface accountService = new AccountService.AccountServiceImpl();
    private static ValorationService.ValorationServiceInterface valorationService = new ValorationService.ValorationServiceImpl();
    private static OpportunityService2.OpportunityService2Interface opportunityService = new OpportunityService2.OpportunityService2Impl();
    private static DiseaseDetailService.IDiseaseDetailService diseaseService = new DiseaseDetailService.DiseaseDetailServiceImpl();
    private static LeadService.LeadServiceInterface leadService = new LeadService.LeadServiceImpl();
    private static FormSubmissionService.FormSubmissionServiceInterface formSubmissionService = new FormSubmissionService.FormSubmissionServiceImpl();
    
    @AuraEnabled(cacheable=true)
    public static Date getDaysFromToday(Integer days) {
        return days == null ? System.today() : System.today().addDays(days);
    } 

    @AuraEnabled(cacheable=true)
    public static Map<String, String> getProvincias() {
        Map<String, String> result = new Map<String, String>();
        for (Schema.PicklistEntry e : Contact.Province__c.getDescribe().getPickListValues()) {
            result.put(e.getValue(), e.getLabel());
        }
        return result;
    }

    @AuraEnabled
    public static Map<String, Object> getValorationUrl(Id valorationId) {            
        return valorationService.getValorationUrl(valorationId);
    }

    @AuraEnabled(cacheable=true)
    public static List<CuantiaMaxima__mdt> getCuantiasMax() {
        List<CuantiaMaxima__mdt> result = new List<CuantiaMaxima__mdt>(
            [
                SELECT Vigencia__c, Cuantia__c
                FROM CuantiaMaxima__mdt
                WHERE Vigencia__c = :System.today().year()
            ]
        );

        if (result.isEmpty()) {
            return new List<CuantiaMaxima__mdt>(
                [
                    SELECT Vigencia__c, Cuantia__c
                    FROM CuantiaMaxima__mdt
                    ORDER BY Vigencia__c DESC
                    LIMIT 1
                ]
            );
        }

        return result;
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, List<LimiteIngresos__mdt>> getCuantiasMin() {
        Map<String, List<LimiteIngresos__mdt>> result = new Map<String, List<LimiteIngresos__mdt>>();

        for (CuantiaMinima__mdt md : [
            SELECT
                MasterLabel,
                DeveloperName,
                (
                    SELECT Id, MasterLabel, CuantiaMensual__c
                    FROM LimitesDeIngresos__r
                    ORDER BY DeveloperName ASC
                )
            FROM CuantiaMinima__mdt
        ]) {
            result.put(md.DeveloperName, md.LimitesDeIngresos__r);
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
    public static Map<String, Object> findDuplicateEmail(String email){
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            Map<String, Object> accountResult = accountService.findDuplicatesByEmail(email);
            Map<Id, Account> accountMap = (Map<Id, Account>) accountResult.get('accounts');
            if (accountMap != null && !accountMap.isEmpty()) {
                Set<Id> accountIds = accountMap.keySet();
                List<Opportunity> oppList = [
                    SELECT Id, AccountId, Name, StageName, Valoration__c
                    FROM Opportunity
                    WHERE AccountId IN :accountIds
                    AND StageName NOT IN ('Closed Lost', 'Closed Won')
                    AND Type = 'IP'
                ];
                
                for (Opportunity opp : oppList) {
                    if (opp.Valoration__c != null) {
                        result.put('valorationId', opp.Valoration__c);
                        result.put('found', true);
                        return result;
                    }
                }                                
            
            } else {
                result.put('found', false);
                return result;
            }
            
            return result;
            
        } catch (Exception e) {
            System.debug('Error en findDuplicateEmail: ' + e.getMessage());
            result.put('found', false);
            result.put('error', e.getMessage());
            return result;
        }
    }

    @AuraEnabled
    public static Id findDuplicateLeads(String phone, String email){
        if(phone != null){
            Map<String, Object> leadResultPhone = leadService.findDuplicatesByPhone(phone);
            Map<Id, Lead> leadMapPhone = (Map<Id, Lead>) leadResultPhone.get('leads');
            if (!leadMapPhone.isEmpty()) return leadMapPhone.keySet().iterator().next(); 
        } 
        
        if(email != null) {
            Map<String, Object> leadResultEmail = leadService.findDuplicatesByEmail(email);
            Map<Id, Lead> leadMapEmail = (Map<Id, Lead>) leadResultEmail.get('leads');        
            if (!leadMapEmail.isEmpty()) return leadMapEmail.keySet().iterator().next();
        }

        return null;
    }

    @AuraEnabled
    public static Date getPlazo(Date startDate, String province) {
        String autonomousCommunity = null;

        if (isMoreThanNDaysAgo(startDate, 60)) {
            return null;
        }

        autonomousCommunity = GeoService.getAutonomousCommunity(province);
        return WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, 30);
    }   
    
    @AuraEnabled
    public static Map<String, Object> updateLeadRating(String leadId, String estado){
        Lead lead = new Lead(
            Id = leadId,
            Rating = estado
        );

        return leadService.updateLead(lead);
    }

    @AuraEnabled
    public static Map<String, Object> updateLeadQuestions(String formWeb){
        Map<String, Object> formularioMap = (Map<String, Object>)JSON.deserializeUntyped(formWeb);
        
        Lead lead = new Lead(
            Id = formularioMap.get('leadId').toString(),
            HasMedicalReports__c = formularioMap.get('HasMedicalReports') != null ? Boolean.ValueOf(formularioMap.get('HasMedicalReports')) : false,
            HasLawyer__c = formularioMap.get('HasLawyer') != null ? Boolean.ValueOf(formularioMap.get('HasLawyer')) : false,
            HasMedicalTribunalDate__c = formularioMap.get('HasMedicalTribunalDate') != null ? Boolean.ValueOf(formularioMap.get('HasMedicalTribunalDate')) : false,
            HasRequestedIP__c = formularioMap.get('HasRequestedIP') != null ? Boolean.ValueOf(formularioMap.get('HasRequestedIP')) : false,
            IsQualified__c = formularioMap.get('Cualifica') != null ? Boolean.ValueOf(formularioMap.get('Cualifica')) : false,
            Segments__c = formularioMap.get('Segmento')!=null ? formularioMap.get('Segmento').toString() : null,
            Rating = 'Hot'
        );

        Map<String, Object> leadMap = leadService.updateLead(lead);
        leadMap.put('cualifica', formularioMap.get('Cualifica'));         

        return leadMap;        
    }   

    @AuraEnabled
    public static void updateFormSubmission(FormSubmission__c fs) {
        formSubmissionService.updateFormSubmission(fs);
    }  
    
    @AuraEnabled
    public static Map<String, Object> createFormSubmission(Decimal step, String source) {  
        FormSubmission__c formSubmission = new FormSubmission__c(
            CurrentStep__c = step,
            Source__c = source
        );        
        return formSubmissionService.createFormSubmission(formSubmission);  
    } 

    @AuraEnabled
    public static Map<String, Object> createOpportunityAccountWeb(String accountId, String formWeb, String source){        
        return opportunityService.createOpportunityFromForm(
                        setFieldsOpportunity(accountId, (Map<String, Object>)JSON.deserializeUntyped(formWeb), source)
                    );       
    }

    @AuraEnabled
    public static Map<String, Object> createValorationAccountWeb(String oppId, String formWeb, String source){        
        return valorationService.createValorationFromForm(
                        setFieldsValoration(oppId, (Map<String, Object>)JSON.deserializeUntyped(formWeb), source)
                    );       
    }

    @AuraEnabled
    public static Map<String, Object> relationOpportunityValorationAccountWeb(String oppId, String valId){   
        return opportunityService.updateFieldsOpportunity(
                    setFieldValorationOpportunity(oppId, valId)
                );
    }    

    @AuraEnabled
    public static Map<String, Object> createDiseaseWeb(String accountId, String oppId, String valId, String formWeb){ 
        Set<Id> objectsIds = new Set<Id>{accountId, oppId, valId};

        return diseaseService.createDiseaseFromWeb(
                setFieldsDisease(objectsIds, (Map<String, Object>)JSON.deserializeUntyped(formWeb))
            );
    }    

    @AuraEnabled
    public static Map<String, Object> createLaborWeb(String accountId, String valId, String formWeb){ 
        Set<Id> objectsIds = new Set<Id>{accountId, valId};
        return laborSituationDetailService.createLaborSituationFromOppForm(
                setFieldsLabor(objectsIds, (Map<String, Object>)JSON.deserializeUntyped(formWeb)));            
    }  

    @AuraEnabled
    public static Map<String, Object> createLeadFromWeb(String formWeb, String source){
        return leadService.createLead(
                setFieldsLead((Map<String, Object>)JSON.deserializeUntyped(formWeb), source));       
    }  

    @AuraEnabled
    public static void asignLead(String leadId){
        List<Lead> listLeads =  new List<Lead>();
        listLeads.add(leadService.getLead(leadId));          
        leadService.leadRoundRobin(listLeads);           
    }  

    @AuraEnabled
    public static Map<String, Object> createDiseaseLeadWeb(String formWeb, String leadId){
        return diseaseService.createDiseaseFromWeb(
            setFieldsDisease(new Set<Id>{leadId}, (Map<String, Object>)JSON.deserializeUntyped(formWeb)));
    }  

    @AuraEnabled 
    public static Map<String, Object> createLaborLeadWeb(String formWeb, String leadId){
        return laborSituationDetailService.createLaborSituationFromOppForm(
            setFieldsLabor(new Set<Id>{leadId}, (Map<String, Object>)JSON.deserializeUntyped(formWeb)));               
    }  

    private static Valoracion__c setFieldsValoration(String oppId, Map<String, Object> formularioMap, String source){
        Valoracion__c val = new Valoracion__c(
            Name = formularioMap.get('Nombre') != null && formularioMap.get('Apellidos') != null ? 'Calculadora Web - ' + Date.today().format() + ' ' + formularioMap.get('Nombre').toString() + ' ' + formularioMap.get('Apellidos').toString() : 'Calculadora Web - ' + Date.today().format(),
            Opportunity__c = oppId,
            LaboralSituation__c = formularioMap.get('SituacionLaboral') != null ? mapSituacionLaboral(formularioMap.get('SituacionLaboral').toString()) : null,
            Source__c = source,
            Stage__c = 'Pendiente',
            BuyerPersona__c = formularioMap.get('BuyerPersona') != null ? formularioMap.get('BuyerPersona').toString() : null,
            Regimen_SS__c =  formularioMap.get('RegimenCotizado') != null ? mapRegimenCotizado(formularioMap.get('RegimenCotizado').toString()) : null,
            NotificationDate__c = formularioMap.get('FechaNotificacion') != null ? Date.valueOf(formularioMap.get('FechaNotificacion').toString()) : null,
            Profession__c = formularioMap.get('Profession') != null ? formularioMap.get('Profession').toString() : null, 
            IP_Actual_Grade__c = formularioMap.get('ActualIPGrade') != null ? formularioMap.get('ActualIPGrade').toString() : null,
            IP_Last_Grade__c = formularioMap.get('OriginalIPGrade') != null ? formularioMap.get('OriginalIPGrade').toString() : null,
            Salary__c =  formularioMap.get('BaseReguladora') != null ? Decimal.valueOf(formularioMap.get('BaseReguladora').toString()) : null,
            Intention__c =  formularioMap.get('Intention') != null ? formularioMap.get('Intention').toString() : null
        );
        List<String> lstBuyerMedical = new List<String>{'persona_1', 'persona_2', 'persona_3', 'persona_4', 'persona_8', 'persona_9', 'persona_11'};
        if(formularioMap.get('BuyerPersona') != null && lstBuyerMedical.contains(formularioMap.get('BuyerPersona').toString())){
            val.MedicalVal__c = true;
        }else if(formularioMap.get('BuyerPersona') != null && formularioMap.get('BuyerPersona').toString() == 'persona_5'){
            val.LegalVal__c = true;
        }else{
            val.PersonalVal__c = true;
        }
        return val;
    }

    private static Opportunity setFieldsOpportunity(String accountId, Map<String, Object> formularioMap, String source){
        RecordType rt = [ SELECT Id FROM RecordType WHERE SobjectType = 'Opportunity' AND DeveloperName = 'Valoracion' LIMIT 1];
        Opportunity opp = new Opportunity(
            AccountId = accountId,
            CloseDate = Date.today().addDays(7),
            StageName = 'Analysing',
            BuyerPersona__c = formularioMap.get('BuyerPersona') != null ? mapBuyerPersona(formularioMap.get('BuyerPersona').toString()) : null,
            SStype__c = formularioMap.get('RegimenCotizado') != null ? formularioMap.get('RegimenCotizado').toString() : null,                
            RecordTypeId = rt.Id,
            ActualIPGrade__c = formularioMap.get('ActualIPGrade') != null ? mapGrados(formularioMap.get('ActualIPGrade').toString()) : null,
            OriginalIP__c = formularioMap.get('OriginalIPGrade') != null ? mapGrados(formularioMap.get('OriginalIPGrade').toString()) : null,
            UsualWork__c = formularioMap.get('Profession') != null ? formularioMap.get('Profession').toString() : null,                
            Source__c = mapSource(source),
            WorkingSituation__c = formularioMap.get('SituacionLaboral') != null ? formularioMap.get('SituacionLaboral').toString() : null,
            Pricebook2Id = '01s0N0000034fVZQAY',
            MainDisease__c = formularioMap.get('mainDiseaseId') != null ? formularioMap.get('mainDiseaseId').toString() : null, 
            YearsWorked__c = formularioMap.get('AnyosCotizados') != null ? Decimal.valueOf(formularioMap.get('AnyosCotizados').toString()) : null,
            WorkedYearsLast10__c = formularioMap.get('AnyosCotizadosUltimosDiez') != null ? Decimal.valueOf(formularioMap.get('AnyosCotizadosUltimosDiez').toString()) : null,
            FinePlazo__c = formularioMap.get('Plazo') != null ? Date.valueOf(formularioMap.get('Plazo').toString()) : null,
            NotificationDate__c = formularioMap.get('FechaNotificacion') != null ? Date.valueOf(formularioMap.get('FechaNotificacion').toString()) : null,
            Type= 'IP'
        );
        return opp;
    }

    private static Opportunity setFieldValorationOpportunity(String oppId, String valId){
        Opportunity opportunity = new Opportunity(
            Id = oppId,
            Valoration__c = valId
        );
        return opportunity;
    }

    private static Lead setFieldsLead(Map<String, Object> formularioMap, String source){ 
        Lead lead = new Lead(
            Rating = 'Cold',
            LeadScoringYearsCotizados__c = formularioMap.get('AnyosCotizados')!=null ? Decimal.valueOf(formularioMap.get('AnyosCotizados').toString()) : null,
            LeadScoringYearsLast10__c = formularioMap.get('AnyosCotizadosUltimosDiez')!=null ? Decimal.valueOf(formularioMap.get('AnyosCotizadosUltimosDiez').toString()) : null,
            BuyerPersona__c = formularioMap.get('BuyerPersona')!=null ? formularioMap.get('BuyerPersona').toString() : null,
            Profession__c = formularioMap.get('Profession')!=null ? formularioMap.get('Profession').toString() : null, 
            WorkSituation__c = formularioMap.get('SituacionLaboral')!=null ? mapSituacionLaboralLead(formularioMap.get('SituacionLaboral').toString()) : null,
            RegimenCotizado__c = formularioMap.get('RegimenCotizado')!=null ? mapRegimenCotizado(formularioMap.get('RegimenCotizado').toString()) : null,
            Birthdate__c = formularioMap.get('FechaNacimiento')!=null ?Date.valueOf(formularioMap.get('FechaNacimiento').toString()) : null,
            FirstName = formularioMap.get('Nombre')!=null ? formularioMap.get('Nombre').toString() : null,
            LastName = formularioMap.get('Apellidos')!=null ? formularioMap.get('Apellidos').toString() : null,
            Email = formularioMap.get('Email')!=null ? formularioMap.get('Email').toString() : null,
            Phone = formularioMap.get('Phone')!=null ? formularioMap.get('Phone').toString() : null,
            Province__c = formularioMap.get('Provincia')!=null ? mapProvincia(formularioMap.get('Provincia').toString()) : null,
            MainDisease__c = formularioMap.get('mainDiseaseLabel')!=null ? formularioMap.get('mainDiseaseLabel').toString() : null,
            Segments__c = formularioMap.get('Segmento')!=null ? formularioMap.get('Segmento').toString() : null,
            Intention__c = formularioMap.get('Intention') != null ? formularioMap.get('Intention').toString() : null,
            NotificationDate__c = formularioMap.get('FechaNotificacion') != null ? Date.valueOf(formularioMap.get('FechaNotificacion').toString()) : null,
            FechaBajaMedica__c = formularioMap.get('FechaBajaMedica') != null ? Date.valueOf(formularioMap.get('FechaBajaMedica').toString()) : null,
            FinePlazo__c = formularioMap.get('Plazo') != null ? Date.valueOf(formularioMap.get('Plazo').toString()) : null,
            ActualIPGrade__c = formularioMap.get('ActualIPGrade') != null ? formularioMap.get('ActualIPGrade').toString() : null,
            OriginalIP__c = formularioMap.get('OriginalIPGrade') != null ? formularioMap.get('OriginalIPGrade').toString() : null,
            LeadSource = source
        );
        leadService.setPhonePrefix(lead);
        return lead;
    }  

    private static List<DiseaseDetail__c> setFieldsDisease(Set<Id> listObjectIds, Map<String, Object> formularioMap){
        DiseaseSelector diseaseSelector = new DiseaseSelector();
        List<DiseaseDetail__c> diseaseList = new List<DiseaseDetail__c>();

        if(formularioMap.get('mainDiseaseId') != null){
            DiseaseDetail__c newDiseaseMain = new DiseaseDetail__c(
                Disease__c = formularioMap.get('mainDiseaseId').toString(),
                Name = formularioMap.get('mainDiseaseLabel') != null 
                            ? formularioMap.get('mainDiseaseLabel').toString() 
                            : null,
                Contingency__c = formularioMap.get('Contingencia') != null ? formularioMap.get('Contingencia').toString() : null,                  
                Main_Disease__c = true
            );
            for(Id objectId : listObjectIds){
                if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Lead' ) newDiseaseMain.Lead__c = objectId; 
                if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Account' ) newDiseaseMain.Account__c = objectId; 
                if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Opportunity' ) newDiseaseMain.Opportunity__c = objectId; 
                if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Valoracion__c' ) newDiseaseMain.Valoracion__c = objectId; 
            }
            diseaseList.add(newDiseaseMain);
        } 

        if(formularioMap.get('secondaryDiseases') != null){
            List<Object> secondaryDiseases = (List<Object>) formularioMap.get('secondaryDiseases');
            for (Object obj : secondaryDiseases) {
                Map<String, Object> tempMap = (Map<String, Object>) obj;
                if(tempMap.get('value') != null && tempMap.get('value').toString() != formularioMap.get('mainDiseaseId').toString()){
                    DiseaseDetail__c newSecondaryDisease = new DiseaseDetail__c(
                        Disease__c = tempMap.get('value').toString(),
                        Name       = tempMap.get('label') != null 
                                    ? tempMap.get('label').toString() 
                                    : null,  
                        Contingency__c = formularioMap.get('Contingencia') != null ? formularioMap.get('Contingencia').toString() : null,
                        Main_Disease__c = false
                    );
                    for(Id objectId : listObjectIds){
                        if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Lead' ) newSecondaryDisease.Lead__c = objectId; 
                        if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Account' ) newSecondaryDisease.Account__c = objectId; 
                        if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Opportunity' ) newSecondaryDisease.Opportunity__c = objectId; 
                        if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Valoracion__c' ) newSecondaryDisease.Valoracion__c = objectId; 
                    }
                    diseaseList.add(newSecondaryDisease);
                }
            }       
        } 
        
        return diseaseList;
    }
    
    private static LaborSituationDetail__c setFieldsLabor(Set<Id> listObjectIds, Map<String, Object> formularioMap){
        LaborSituationDetail__c lab = new LaborSituationDetail__c(           
            Active__c = true,
            Contingencia__c = formularioMap.get('Contingencia') != null ? formularioMap.get('Contingencia').toString() : null
        );

        for(Id objectId : listObjectIds){
            if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Lead' ) lab.Lead__c = objectId; 
            if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Account' ) lab.Cliente__c = objectId; 
            if( getObjectTypeFromId(objectId)!= null && getObjectTypeFromId(objectId) == 'Valoracion__c' ) lab.Valoracion__c = objectId; 
        }

        if(formularioMap.get('FechaBajaMedica') != null){
            lab.Name = 'Baja médica' + ' - ' +  Date.valueOf(formularioMap.get('FechaBajaMedica').toString()).format();
            lab.InitialDate__c = Date.valueOf(formularioMap.get('FechaBajaMedica').toString());
            lab.ProbablyDate__c = Date.valueOf(formularioMap.get('ProbablyDate').toString());
            lab.Type__c = 'Baja médica';
        }else if(formularioMap.get('Fecha_Paro') != null){
            lab.Name = 'Desempleo' + ' - ' +  Date.valueOf(formularioMap.get('Fecha_Paro').toString()).format();
            lab.InitialDate__c = Date.valueOf(formularioMap.get('Fecha_Paro').toString());
            lab.Type__c = 'Desempleo';
        }else{
            lab.Name = 'Alta' + ' - ' + Date.today().format();
            lab.Type__c = 'Alta';
        }
        return lab;
    } 

    private static String getObjectTypeFromId(Id externalId) {
        String prefix = ((String)externalId).substring(0, 3);
        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        
        for (Schema.SObjectType sObjType : globalDescribe.values()) {
            Schema.DescribeSObjectResult describe = sObjType.getDescribe();
            if (describe.getKeyPrefix() == prefix) {
                return describe.getName(); 
            }
        }
        return 'Desconocido';
    }       

    private static Boolean isMoreThanNDaysAgo(Date startDate, Integer days) {
        return startDate == null ? false : startDate.addDays(days) < System.today();
    } 
    
    private static String mapProvincia(String provincia){
        Map<String, String> listProvincia = new Map<String, String>{
            '15' => 'A Coruna',
            '01' => 'Álava',
            '02' => 'Albacete',
            '03' => 'Alicante',
            '04' => 'Almeria',
            '33' => 'Asturias',
            '05' => 'Avila',
            '06' => 'Badajoz',
            '08' => 'Barcelona',
            '09' => 'Burgos',
            '10' => 'Caceres',
            '11' => 'Cadiz',
            '39' => 'Cantabria',
            '12' => 'Castellon',
            '13' => 'Ciudad Real',
            '14' => 'Cordoba',
            '16' => 'Cuenca',
            '17' => 'Girona',
            '18' => 'Granada',
            '19' => 'Guadalajara',
            '20' => 'Guipúzkoa',
            '21' => 'Huelva',
            '22' => 'Huesca',
            '07' => 'Islas Baleares',
            '23' => 'Jaén',
            '26' => 'La Rioja',
            '35' => 'Las Palmas',
            '24' => 'León',
            '25' => 'Lleida',
            '27' => 'Lugo',
            '28' => 'Madrid',
            '29' => 'Málaga',
            '30' => 'Murcia',
            '31' => 'Navarra',
            '32' => 'Orense',
            '34' => 'Palencia',
            '36' => 'Pontevedra',
            '37' => 'Salamanca',
            '38' => 'Santa Cruz de Tenerife',
            '40' => 'Segovia',
            '41' => 'Sevilla',
            '42' => 'Soria',
            '43' => 'Tarragona',
            '44' => 'Teruel',
            '45' => 'Toledo',
            '46' => 'Valencia',
            '47' => 'Valladolid',
            '48' => 'Vizcaya',
            '49' => 'Zamora',
            '50' => 'Zaragoza',
            '52' => 'Melilla',
            '51' => 'Ceuta'
        }; 
        return listProvincia.containsKey(provincia) ? listProvincia.get(provincia) : null;
    }       

    private static String mapRegimenCotizado(String regimenCotizadoCalculator) {

        List<String> lstAccountRegimeValues = regimenCotizadoCalculator.split(';');

        List<String> MapRegimeValues = new List<String>();
        
         Map<String, String> regimenMap = new Map<String, String>{
            '01' => 'Régimen General',
            '02' => 'RETA',
            '03' => 'Trabajadores del Hogar',
            '04' => 'Régimen del Mar',
            '05' => 'Funcionario - Clases Pasivas' 
        };

        for (String reg : lstAccountRegimeValues ) {
            MapRegimeValues.add(regimenMap.containsKey(reg) ? regimenMap.get(reg) : null);
        }      
        
        return !MapRegimeValues.isEmpty() ? String.join(MapRegimeValues, ';') : null;
    }

    private static String mapSituacionLaboral(String laboral){
        Map<String, String> workSituacionLaboral = new Map<String, String>{
            '01' => 'Baja médica',
            '02' => 'Alta',
            '03' => 'Desempleo'
        };
        return workSituacionLaboral.containsKey(laboral) ? workSituacionLaboral.get(laboral) : null;
    }    
    
    private static String mapSituacionLaboralLead(String laboral){
        Map<String, String> workSituacionLaboral = new Map<String, String>{
            '01' => 'Baja Médica',
            '02' => 'Alta',
            '03' => 'Desempleo'
        };
        return workSituacionLaboral.containsKey(laboral) ? workSituacionLaboral.get(laboral) : null;
    }     
    
    private static String mapSource(String Source){
        Map<String, String> sourceMap = new Map<String, String>{
            'Calculadora IP'=> '01',
            'Form' => '02',
            'Teléfono' => '03',
            'Interno' => '08'
        };
        return sourceMap.containsKey(Source) ? sourceMap.get(Source) : null;
    }

    private static String mapGrados(String Grado){
        Map<String, String> gradoMap = new Map<String, String>{
            'IPT'  => '01',
            'IPTC' => '02',
            'IPA'  => '03',
            'GI'   => '04',
            'Ninguno' => '05'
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