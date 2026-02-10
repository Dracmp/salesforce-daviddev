public without sharing class CipResultadosController {
    private static ValorationService.ValorationServiceInterface valorationService = new ValorationService.ValorationServiceImpl();
    private static AccountService.AccountServiceInterface accountService = new AccountService.AccountServiceImpl();

    
    private static String getSandboxName() {
        System.Domain d = System.DomainParser.parse(URL.getOrgDomainUrl());
        return d.getSandboxName();
    }

    
    @AuraEnabled
    public static Map<String, Object> findDuplicatePhone(String phone) {
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            Map<String, Object> accountResult = accountService.findDuplicatesByPhone(phone);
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
                
                Account oldestAccount;
                for (Account acc : accountMap.values()) {
                    if (oldestAccount == null || acc.CreatedDate < oldestAccount.CreatedDate) {
                        oldestAccount = acc;
                    }
                }
                if (oldestAccount != null) {
                    result.put('accountId', oldestAccount.Id);
                    result.put('found', true);
                } else {
                    result.put('found', false);
                    return result;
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
    public static Map<String, Object> getValorationUrl(Id valorationId) {
        Map<String, Object> result = new Map<String, Object>();
        try {
            
            Valoracion__c val = [SELECT Id, Name, Account_Name__c, Stage__c, Type__c, Opportunity__c
                                FROM Valoracion__c
                                WHERE Id =:valorationId  
                                LIMIT 1
                                ];
            String sandbox = getSandboxName();
            String environment;
            String status = val.Stage__c == 'Sin iniciar' ? '' : '_Iniciada';
            if (sandbox == 'int') {
                environment = 'Int_Valoracion';
            } else if (sandbox == 'uat') {
                environment = 'Uat_Valoracion';
            } else {
                environment = 'Prod_Valoracion';
            }
            String metadataLabel = environment + status;
            
            Custom_Site_URL__mdt metadata = [
                SELECT URL__c 
                FROM Custom_Site_URL__mdt 
                WHERE DeveloperName = :metadataLabel 
                LIMIT 1
            ];
            
            result.put('success', true);
            result.put('status', status);
            result.put('url', metadata.URL__c);
            
        } catch (Exception e) {
            System.debug('Error fetching Custom Metadata: ' + e.getMessage());
            result.put('success', false);
            result.put('error', e.getMessage());
        }
        
        return result;
    }
    
    
    @AuraEnabled
    public static Map<String, Object> createValorationFromCalculatorInterview(CalculatorInterview__c ci) {
        Map<String, Object> result = new Map<String, Object>();

        
        Savepoint sp = Database.setSavepoint();
        fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
        new List<Schema.SObjectType>{
            Valoracion__c.SObjectType,
            DiseaseDetail__c.SObjectType,
            LaborSituationDetail__c.SObjectType,
            Opportunity.SObjectType
        }
        );
        
        try {
            Valoracion__c valoracion = new Valoracion__c(
                Name = 'Calculadora ' + Date.today().format() + ' ' + ci.Nombre__c,
            LaboralSituation__c = getLaboralSituationValue(ci.SituacionLaboral__c),
            Opportunity__c = ci.OpportunityId__c,
            IPT_Pension__c = ci.ResultadoIpt__c,
            IPA_Pension__c = ci.ResultadoIpa__c,
            GI_Pension__c = ci.ResultadoGi__c,
            Source__c = 'Calculadora IP',
            BuyerPersona__c = mapBuyerPersona(ci.BuyerPersona__c),
            RegulatoryBase__c = ci.BaseReguladora__c,
            Regimen_SS__c = mapRegimenCotizado(ci.RegimenCotizado__c),
            Profession__c = ci.Profesion__c
                );
            
            Map<String, Object> valorationResult = valorationService.createValorationFromForm(valoracion);
            updateRelatedRecords(ci.Id, ci.OpportunityId__c, ci.AccountId__c, (Id)valorationResult.get('valorationId'), uow);
            
            result.put('success', true);
            result.put('valorationId', valorationResult.get('valorationId'));
            return result;
            
        } catch(Exception e) {
            Database.rollback(sp);
            result.put('success', false);
            result.put('error', e.getMessage());
            return result;
        }
    }
    
    private static String mapBuyerPersona(String buyerP) {
        Map<String, String> buyerPMap = new Map<String, String>{
            '01' => 'persona_1',
            '02' => 'persona_2',
            '03' => 'persona_3',
            '04' => 'persona_4',
            '05' => 'persona_5',
            '06' => 'persona_6',
            '07' => 'persona_7',
            '08' => 'persona_8',
            '09' => 'persona_9',
            '10' => 'persona_10',
            '11' => 'persona_11',
            '16' => 'persona_16',
            '99' => 'persona_14'
        };
        
        return buyerPMap.containsKey(buyerP) ? buyerPMap.get(buyerP) : null;
    }
    
    private static String mapRegimenCotizado(String regimenCotizadoCalculator) {
        Map<String, String> regimenMap = new Map<String, String>{
            '01' => 'Régimen General',
            '02' => 'RETA',
            '03' => 'Trabajadores del Hogar',
            '04' => 'Régimen del Mar',
            '05' => 'Funcionario - Clases Pasivas'
        };
        
        return regimenMap.containsKey(regimenCotizadoCalculator) ? regimenMap.get(regimenCotizadoCalculator) : null;
    }
    
    private static String getLaboralSituationValue(String situacionLaboral) {
        Map<String, String> situacionMap = new Map<String, String>{
            '01' => 'Baja médica',
            '02' => 'Alta',
            '03' => 'Paro',
            '04' => 'Pensionista'
        };
        return situacionMap.get(situacionLaboral);
    }
    
    private static void updateRelatedRecords(Id calculatorInterviewId, Id calculatorOppId, Id calculatorAccountId, Id valorationId, fflib_ISObjectUnitOfWork uow) {
        List<DiseaseDetail__c> diseaseDetails = [
            SELECT Id, Name, Valoracion__c
            FROM DiseaseDetail__c 
            WHERE Respuestas_Calculadora__c = :calculatorInterviewId
        ];

        List<LaborSituationDetail__c> laborDetails = [
            SELECT Id, Name, Type__c, Active__c, Valoracion__c
            FROM LaborSituationDetail__c
            WHERE Respuestas_Calculadora__c = :calculatorInterviewId
        ];
        
        for(DiseaseDetail__c dd : diseaseDetails) {
            dd.Valoracion__c = valorationId;
            dd.Opportunity__c = calculatorOppId;
            dd.Account__c = calculatorAccountId;
            uow.registerDirty(dd);
        }
        

        for(LaborSituationDetail__c ld : laborDetails) {
            ld.Valoracion__c = valorationId;
            ld.Cliente__c = calculatorAccountId;
            uow.registerDirty(ld);
        }

        Opportunity opp = new Opportunity(
            Id = calculatorOppId,
            Valoration__c = valorationId
        );

        uow.registerDirty(opp);
        uow.commitWork();
    }

    @AuraEnabled
    public static void updateAccountFromInterview(CalculatorInterview__c interview, Boolean phone) {

        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{
                Account.SObjectType
            }
        );

        Account acc = new Account(
            Id = interview.AccountId__c   
        );
       
        if(!phone){                    
            acc.Phone = interview.Telefono__c;
        }else{
            acc.PersonEmail = interview.Email__c;
        }

        uow.registerDirty(acc);
        uow.commitWork();    
    }

    @AuraEnabled
    public static void createLaborSituationDetail (CalculatorInterview__c ci){

        fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{
                LaborSituationDetail__c.SObjectType
            }
        );

        try {
            LaborSituationDetail__c laborSituation = new LaborSituationDetail__c();
            laborSituation.Respuestas_Calculadora__c = ci.Id;
            
            Map<String, String> contingenciaMap = new Map<String, String>{
                '01' => 'Accidente de trabajo',
                '02' => 'Accidente No Laboral',
                '03' => 'Enfermedad común',
                '04' => 'Enfermedad profesional'
            };
            
            if (contingenciaMap.containsKey(ci.Contingencia__c)) {
                laborSituation.Contingencia__c = contingenciaMap.get(ci.Contingencia__c);
            }

            laborSituation.Active__c = true;   
            laborSituation.Type__c = 'Pensionista';
            laborSituation.Name =  laborSituation.Type__c +' - ' + Date.today().format();
            
            uow.registerNew(laborSituation);
            uow.commitWork();
        } catch (Exception e) {
            throw new AuraHandledException('Error in createDisease: ' + e.getMessage());
        }
    }
}