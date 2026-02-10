public with sharing class NewClientOpportunityController {
    
    private static OpportunityService2.OpportunityService2Interface opportunityService = new OpportunityService2.OpportunityService2Impl();
    private static ValorationService.ValorationServiceInterface valorationService = new ValorationService.ValorationServiceImpl();
    private static LaborSituationDetailService.ILaborSituationDetailService laborSituationDetailService = new LaborSituationDetailService.LaborSituationDetailServiceImpl();
    private static INSSResolutionService.INSSResolutionServiceInterface inssResolutionService = new INSSResolutionService.INSSResolutionServiceImpl();
    private static DiseaseDetailService.IDiseaseDetailService diseaseDetailService = new DiseaseDetailService.DiseaseDetailServiceImpl();
    
    
    @AuraEnabled(cacheable=true)
    public static List<Account> getAccountByEmail(String email) {
        Set<String> emailSet = new Set<String>();
        emailSet.add(email);
        AccountSelector selector = new AccountSelector();
        return selector.selectByEmail(emailSet);
    }
    
    @AuraEnabled
    public static Map<String, Object> getOpportunitiesWithValoration(Id accountId) {
        Map<String, Object> result = new Map<String, Object>();
        
        List<Valoracion__c> valoraciones = [SELECT Id, Name, Opportunity__c FROM Valoracion__c WHERE Opportunity__r.AccountId = :accountId];
        List<Id> oportunidadesIds = new List<Id>();
        Map<Id, Map<String, String>> valoracionByOppId = new Map<Id, Map<String, String>>();
        
        for(Valoracion__c valoracion : valoraciones) {
            oportunidadesIds.add(valoracion.Opportunity__c);
            Map<String, String> valoracionInfo = new Map<String, String>();
            valoracionInfo.put('id', valoracion.Id);
            valoracionInfo.put('name', valoracion.Name);
            valoracionByOppId.put(valoracion.Opportunity__c, valoracionInfo);
        }
        
        List<Opportunity> opportunities = [SELECT Id, StageName, CreatedDate FROM Opportunity WHERE Id IN :oportunidadesIds];
        
        result.put('opportunities', opportunities);
        result.put('valoracionMap', valoracionByOppId);
        
        return result;
    }
    
    @AuraEnabled
    public static List<Opportunity> getOpportunitiesWithoutValoration(Id accountId) {
        List<Opportunity> oportunidades = [SELECT Id, StageName, CreatedDate FROM Opportunity WHERE AccountId = :accountId];
        List<Valoracion__c> valoraciones = [SELECT Opportunity__c FROM Valoracion__c WHERE Opportunity__r.AccountId = :accountId];
        List<Id> oportunidadesIdsConValoracion = new List<Id>();
        for(Valoracion__c valoracion : valoraciones) {
            oportunidadesIdsConValoracion.add(valoracion.Opportunity__c);
        }
        List<Opportunity> oportunidadesSinValoracion = new List<Opportunity>();
        for(Opportunity oportunidad : oportunidades) {
            if(!oportunidadesIdsConValoracion.contains(oportunidad.Id)) {
                oportunidadesSinValoracion.add(oportunidad);
            }
        }
        return oportunidadesSinValoracion;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Map<String,String>> getSSTypePicklistValues() {
        List<Map<String,String>> picklistValues = new List<Map<String,String>>();
        
        Schema.DescribeFieldResult fieldResult = Opportunity.SStype__c.getDescribe();
        List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();
        
        for(Schema.PicklistEntry entry : picklistEntries) {
            Map<String,String> value = new Map<String,String>();
            value.put('label', entry.getLabel());
            value.put('value', entry.getValue());
            picklistValues.add(value);
        }
        
        return picklistValues;
    }
    
    @AuraEnabled
    public static Date calculateDeadline(Date notificationDate, String province) {
        String autonomousCommunity = GeoService.getAutonomousCommunity(province);
        return WorkingDaysService.addWorkingDays( autonomousCommunity, notificationDate, 30);
    }
    
    public class OpportunityDTO {
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public Id accountId { get; set; }
        @AuraEnabled public String buyerPersona { get; set; }
        @AuraEnabled public List<String> sstype { get; set; }
        @AuraEnabled public String service { get; set; }
        @AuraEnabled public String source { get; set; }
        @AuraEnabled public Boolean inPersonBooking { get; set; }
        @AuraEnabled public String ipActualGrade { get; set; }
        @AuraEnabled public String ipLastGrade { get; set; }
        @AuraEnabled public String Profession { get; set; }
        @AuraEnabled public Id oldValorationId { get; set; }
        @AuraEnabled public String clientEmail { get; set; }
        @AuraEnabled public String WorkingSituation { get; set; }
        @AuraEnabled public Date FinePlazo { get; set; }
        @AuraEnabled public Date NotificationDate { get; set; }
        @AuraEnabled public String TieneIpReconocida { get; set; }
        @AuraEnabled public Decimal YearsWorked { get; set; }
        @AuraEnabled public Decimal WorkedYearsLast10 { get; set; }
        @AuraEnabled public String Type { get; set; }
    }
    
    @AuraEnabled
    public static Map<String, Object> createNewOpportunity(OpportunityDTO opportunityDTO) {
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            RecordType rt = [ SELECT Id FROM RecordType WHERE SobjectType = 'Opportunity' AND DeveloperName = 'Valoracion' LIMIT 1];
            
            Opportunity opp = new Opportunity(
                AccountId = opportunityDTO.accountId,
            Name = 'Opp IP ' + Date.today().format() + ' ' + opportunityDTO.name,
            StageName = 'Analysing',
            InPersonBooking__c = opportunityDTO.inPersonBooking,
            SStype__c = String.join(opportunityDTO.sstype, ';'),
            BuyerPersona__c = opportunityDTO.buyerPersona,
            ActualIPGrade__c = opportunityDTO.ipActualGrade,
            RecordTypeId = rt.Id,
            OriginalIP__c = opportunityDTO.ipLastGrade,
            UsualWork__c = opportunityDTO.Profession,
            CloseDate = Date.today().addDays(7),
            Type = opportunityDTO.Type,
            Source__c = '08',
            WorkingSituation__c = opportunityDTO.WorkingSituation,
            FinePlazo__c = opportunityDTO.FinePlazo,
            NotificationDate__c = opportunityDTO.NotificationDate,
            TieneIpReconocida__c = opportunityDTO.TieneIpReconocida,
            YearsWorked__c = opportunityDTO.YearsWorked,
            WorkedYearsLast10__c = opportunityDTO.WorkedYearsLast10
                );
            
            Map<String, Object> createResult = opportunityService.createOpportunityFromForm(opp);
            result.putAll(createResult);
        } catch (Exception e) {
            System.debug('Error creating Opportunity: ' + e.getMessage());
            result.put('success', false);
            result.put('error', e.getMessage());
        }
        
        return result;
    }    
    
    @AuraEnabled
    public static Map<String, Object> updateClosedOpportunity(String opportunityId, OpportunityDTO opportunityDTO) {
        Map<String, Object> result = new Map<String, Object>();
        
        Savepoint sp = Database.setSavePoint();
        fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
        new List<Schema.SObjectType>{ Opportunity.sObjectType});
        
        try {
            Opportunity opp = new Opportunity(Id = opportunityId);
            opp.Name = 'Opp IP ' + Date.today().format() + ' ' + opportunityDTO.name;
            opp.StageName = 'Analysing';
            opp.InPersonBooking__c = opportunityDTO.inPersonBooking;
            opp.BuyerPersona__c = opportunityDTO.buyerPersona;
            opp.ActualIPGrade__c = opportunityDTO.ipActualGrade;
            opp.OriginalIP__c = opportunityDTO.ipLastGrade;
            opp.CloseDate = Date.today().addDays(7);
            opp.Type = 'IP';
            opp.Source__c = '08';
            
            uow.registerDirty(opp);
            uow.commitWork();
            
            if(opportunityDTO.oldValorationId != null){
                updateValorationInfo(opportunityDTO.oldValorationId);
                reactivateUserExperience(opportunityDTO.clientEmail);
            }
            
            result.put('success', true);
            result.put('opportunityId', opp.Id);
        } catch (Exception e) {
            System.debug('Error updating Opportunity: ' + e.getMessage());
            result.put('success', false);
            result.put('error', e.getMessage());
        }
        
        return result;
    }
    
    private static void updateValorationInfo(Id valorationId) {
        Valoracion__c valoration = [SELECT Id, Name, Opportunity__c, NotificationDate__c, EndDate__c, IP_Actual_Grade__c, IP_Last_Grade__c, BuyerPersona__c, Profession__c, Stage__c FROM Valoracion__c WHERE Id = :valorationId LIMIT 1];
        if (valoration == null) {
            throw new DmlException('No se encontró la valoración especificada.');
        }
        Savepoint sp = Database.setSavePoint();
        fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
        new List<Schema.SObjectType>{ Valoracion__c.sObjectType});
        
        try{
            valoration.Stage__c = 'Bloque 2';
            uow.registerDirty(valoration);
            uow.commitWork();
            
        } catch (Exception e) {
            System.debug('Error updating Opportunity: ' + e.getMessage());
        }
    }
    
    private static void reactivateUserExperience(String email) {
        
        UserSelector userSelector = new UserSelector();
        User user = userSelector.selectByEmail(email).get(0);
        if(user != null) {
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<SObjectType>{ Schema.User.SObjectType });
            
            try {
                user.IsActive = true;
                uow.registerDirty(user);
                uow.commitWork();
            } catch(Exception e) {
                System.debug('Error reactivating user: ' + e.getMessage());
            }
        }
    }   
    
    public class ValorationDTO {
        @AuraEnabled public Id oppId { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String buyerPersona { get; set; }
        @AuraEnabled public Date endDate { get; set; }
        @AuraEnabled public String ipActualGrade { get; set; }
        @AuraEnabled public String ipLastGrade { get; set; }
        @AuraEnabled public Date notificationDate { get; set; }
        @AuraEnabled public String profession { get; set; }
        @AuraEnabled public String clientEmail { get; set; }
        @AuraEnabled public String currentUserDivision { get; set; }
        @AuraEnabled public Id contactId { get; set; }
        @AuraEnabled public List<String> regimen { get; set; }
        @AuraEnabled public String LaboralSituation { get; set; }
    }
    
    @AuraEnabled
    public static Map<String, Object> createValoration(ValorationDTO valorationDTO) {
        Map<String, Object> result = new Map<String, Object>();
        try {
            Valoracion__c valoration = new Valoracion__c(
                Name = 'Interno IP ' + Date.today().format() + ' ' + valorationDTO.name,
            Opportunity__c = valorationDTO.oppId,
            NotificationDate__c = valorationDTO.notificationDate,
            EndDate__c = valorationDTO.endDate,
            Source__c = 'Interno',
            IP_Actual_Grade__c = valorationDTO.ipActualGrade,
            IP_Last_Grade__c = valorationDTO.ipLastGrade,
            BuyerPersona__c = valorationDTO.buyerPersona,
            Profession__c = valorationDTO.profession,
            Regimen_SS__c = String.join(valorationDTO.regimen, ';'),
            LaboralSituation__c = valorationDTO.LaboralSituation
                );

            List<String> lstBuyerMedical = new List<String>{'persona_1', 'persona_2', 'persona_3', 'persona_4', 'persona_8', 'persona_9', 'persona_11'};
            if(lstBuyerMedical.contains(valorationDTO.buyerPersona)){
                valoration.MedicalVal__c = true;
            }else if(valorationDTO.buyerPersona == 'persona_5'){
                valoration.LegalVal__c = true;
            }else{
                valoration.PersonalVal__c = true;
            }
            
            Map<String, Object> createResult = valorationService.createValorationFromForm(valoration);
            result.putAll(createResult);
            
            if (result.containsKey('success') && (Boolean) result.get('success')) {
                Opportunity opp = new Opportunity(
                    Id = valorationDTO.oppId,
                    Valoration__c = (Id)createResult.get('valorationId')
                );
                update opp;
                
                prepareAndSendValorationEmail((Id)createResult.get('valorationId'), valorationDTO.contactId, valorationDTO.currentUserDivision, valorationDTO.clientEmail);
            }
            
        } catch(Exception e) {
            result.put('success', false);
            result.put('error', e.getMessage());
        }
        return result;
    }
    
    public class LaborDetailDTO {
        @AuraEnabled public Id accountId { get; set; }
        @AuraEnabled public Id valorationId { get; set; }
        @AuraEnabled public Date initialDate { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public String type { get; set; }
        @AuraEnabled public Boolean active { get; set; }
    }    
    
    @AuraEnabled
    public static Map<String, Object> createLaborSituationDetail(LaborDetailDTO laborDetailDTO) {
        Map<String, Object> result = new Map<String, Object>();
        try {
            LaborSituationDetail__c laborSituation = new LaborSituationDetail__c(
                Cliente__c = laborDetailDTO.accountId,
                Valoracion__c	 = laborDetailDTO.valorationId,
                Description__c = laborDetailDTO.description,
                Type__c = laborDetailDTO.type,
                Active__c = laborDetailDTO.active
            );
            
            if(laborDetailDTO.initialDate != null){
                laborSituation.InitialDate__c =  laborDetailDTO.initialDate;
                laborSituation.Name =  laborDetailDTO.type +' - ' + laborDetailDTO.initialDate.format();
            }else{
                laborSituation.Name =  laborDetailDTO.type +' - ' + Date.today().format();
            }
            
            Map<String, Object> createResult = laborSituationDetailService.createLaborSituationFromOppForm(laborSituation);
            result.putAll(createResult);
        } catch(Exception e) {
            result.put('success', false);
            result.put('error', e.getMessage());
        }
        return result;
    }    
    
    public class DiseaseDetailDTO {
        @AuraEnabled public Id mainDiseaseId { get; set; }
        @AuraEnabled public Id accountId { get; set; }
        @AuraEnabled public Id oppId { get; set; }
        @AuraEnabled public Id valorationId { get; set; }
        @AuraEnabled public List<Map<Object, Object>> secondaryDiseasesMap { get; set; }
        @AuraEnabled public List<Map<String, Object>> inputDiseaseNotFoundMap { get; set; }
    }    
    
    @AuraEnabled
    public static Map<String, Object> createDisease(DiseaseDetailDTO diseaseDetailDTO) {
        Map<String, Object> result = new Map<String, Object>();
        try {
            DiseaseDetail__c diseaseDetail = new DiseaseDetail__c(
                Account__c = diseaseDetailDTO.accountId,
            Opportunity__c = diseaseDetailDTO.oppId,
            Valoracion__c = diseaseDetailDTO.valorationId
                );
            
            Map<String, Object> createResult = diseaseDetailService.createDiseasesFromOppForm(
                diseaseDetail,
            diseaseDetailDTO.mainDiseaseId,
            (diseaseDetailDTO.inputDiseaseNotFoundMap != null && !diseaseDetailDTO.inputDiseaseNotFoundMap.isEmpty() && diseaseDetailDTO.inputDiseaseNotFoundMap.get(0).get('type') == 'primary')
                ? (Map<String, Object>) diseaseDetailDTO.inputDiseaseNotFoundMap.get(0)
                : new Map<String, Object>(),
            diseaseDetailDTO.secondaryDiseasesMap,
            diseaseDetailDTO.inputDiseaseNotFoundMap);
            result.putAll(createResult);
            
        } catch (Exception e) {
            throw new AuraHandledException('Error in createDisease: ' + e.getMessage());
        }
        
        return result;
    }
    
    public class InssResolutionDTO {
        @AuraEnabled public Date notificationDate { get; set; }
        @AuraEnabled public Date endDate { get; set; }
        @AuraEnabled public String resolutionType { get; set; }
        @AuraEnabled public Date resolutionDate { get; set; }
        @AuraEnabled public Boolean workedAfterPension { get; set; }
        @AuraEnabled public String ipActualGrade { get; set; }
        @AuraEnabled public String ipLastGrade { get; set; }
        @AuraEnabled public Id laborSituationId { get; set; }
        @AuraEnabled public Id mainDiseaseDetailId { get; set; }
        @AuraEnabled public Id valorationId { get; set; }
        @AuraEnabled public String result { get; set; }
    }
    
    @AuraEnabled
    public static Map<String, Object> createInssResolution(InssResolutionDTO inssResolutionDTO) {
        Map<String, Object> result = new Map<String, Object>();
        try {
            INSSResolution__c inssResolution = new INSSResolution__c(
                NotificationDate__c = inssResolutionDTO.notificationDate,
            EndDate__c = inssResolutionDTO.endDate,
            ResolutionType__c = inssResolutionDTO.resolutionType,
            ResolutionDate__c = inssResolutionDTO.resolutionDate,
            Result__c = 'Declara IP',
            WorkedAfterPension__c = inssResolutionDTO.workedAfterPension,
            IP_Actual_Grade__c = inssResolutionDTO.ipActualGrade,
            IP_Last_Grade__c = inssResolutionDTO.ipLastGrade,
            LaborSituation__c = inssResolutionDTO.laborSituationId,
            MainDisease__c = inssResolutionDTO.mainDiseaseDetailId,
            Valoration__c = inssResolutionDTO.valorationId
                );
            
            Map<String, Object> createResult = inssResolutionService.createINSSResolutionFromForm(inssResolution);
            result.putAll(createResult);
            
        } catch(Exception e) {
            result.put('success', false);
            result.put('error', e.getMessage());
        }
        return result;
    }
    
    @AuraEnabled
    public static Map<String, Object> deleteAccountDuplicated(Id accountId) {
        Map<String, Object> result = new Map<String, Object>();
        fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
        new List<Schema.SObjectType>{ Account.sObjectType});
        
        try {
            AccountSelector accountSelector = new AccountSelector();
            List<Account> lstAccount = accountSelector.selectById(new Set<Id> {accountId});
            
            if (lstAccount.isEmpty()) {
                throw new AuraHandledException('No se encontró la cuenta especificada.');
            }
            
            uow.registerDeleted(lstAccount);
            uow.commitWork();
            
            result.put('success', true);
        } catch (Exception e) {
            result.put('success', false);
            result.put('error', 'Error al eliminar la cuenta: ' + e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
    
    private static void prepareAndSendValorationEmail(Id valorationId, Id contactId, String userDivision, String clientEmail) {
        EmailNotificationService.IEmailNotificationService service = new EmailNotificationService.EmailNotificationServiceImpl();
        UserSelector userSelector = new UserSelector();
        String templateApiName;
        String orgDisplayName = 'Valoraciones Campmany'; 
        Id currentUserId = UserInfo.getUserId();
        User currentUser = userSelector.selectById(new Set<Id> {currentUserId})[0];
        
        String[] toAddresses  = new String[] { clientEmail };
        
        templateApiName = 'Valoration_Welcome_No_G2_1737012290165';        
        
        EmailTemplate template = [
                SELECT Id
                FROM EmailTemplate
                WHERE DeveloperName = :templateApiName
                LIMIT 1
            ];
        
        OrgWideEmailAddress orgWideEmail = [
                SELECT Id 
                FROM OrgWideEmailAddress 
                WHERE DisplayName = :orgDisplayName 
                LIMIT 1
            ];
        
        service.sendEmailWithTemplate(valorationId,contactId, toAddresses, template, orgWideEmail.Id);
    }

    public class AccountDTO {
        @AuraEnabled public Id accountId { get; set; }
        @AuraEnabled public String BuyerPersona { get; set; }
        @AuraEnabled public String Profession { get; set; }
        @AuraEnabled public String WorkSituation { get; set; }
        @AuraEnabled public Decimal LeadScoringYearsCotizados { get; set; }
        @AuraEnabled public Decimal LeadScoringYearsLast10 { get; set; }
        @AuraEnabled public List<String> Regimen { get; set; }
    }
    
    @AuraEnabled
    public static Map<String, Object> setAccountFields(AccountDTO accountDTO) {
        Map<String, Object> result = new Map<String, Object>();

        fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(new List<Schema.SObjectType>{ Account.sObjectType});

            try {
            Account acc = new Account(Id = accountDTO.accountId);
            acc.BuyerPersona__pc                = accountDTO.BuyerPersona;
            acc.Profession__pc                  = accountDTO.Profession;
            acc.WorkSituation__pc               = accountDTO.WorkSituation;            
            acc.LeadScoringYearsCotizados__pc   = accountDTO.LeadScoringYearsCotizados;            
            acc.LeadScoringYearsLast10__pc      = accountDTO.LeadScoringYearsLast10;            
            acc.R_gimen_SS__c                   = String.join(accountDTO.Regimen, ';');           

            uow.registerDirty(acc);
            uow.commitWork();
            result.put('success', true);
        } catch (Exception e) {
            System.debug('Error update Account: ' + e.getMessage());
            result.put('success', false);
            result.put('error', e.getMessage());
        }
        
        return result;
    }
    
}