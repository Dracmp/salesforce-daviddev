public without sharing class CalculatorInterviewService {
    static final Set<String> phoneBlackList = new Set<String>();
    
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getProvincias() {
        Map<String, String> result = new Map<String, String>();
        for (Schema.PicklistEntry e : CalculatorInterview__c.Provincia__c.getDescribe().getPickListValues()) {
            result.put(e.getValue(), e.getLabel());
        }
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static List<PorcentajeBaseReguladora__mdt> getPorcentajeAplicablePorPeriodo(Integer year) {
        year = year == null ? System.now().year() : year;

        List<PorcentajeBaseReguladora__mdt> results = new List<PorcentajeBaseReguladora__mdt>(
            [
                SELECT
                    Id,
                    PrimerosQuinceAnyos__c,
                    (
                        SELECT Id, MesInicio__c, MesFin__c, Coeficiente__c
                        FROM MesesAdicionales__r
                        ORDER BY MesInicio__c ASC
                    )
                FROM PorcentajeBaseReguladora__mdt
                WHERE PeriodoAplicacionFin__c >= :year
                ORDER BY PeriodoAplicacionInicio__c ASC
                LIMIT 1
            ]
        );

        if (results.isEmpty()) {
            return new List<PorcentajeBaseReguladora__mdt>(
                [
                    SELECT
                        Id,
                        PrimerosQuinceAnyos__c,
                        (
                            SELECT Id, MesInicio__c, MesFin__c, Coeficiente__c
                            FROM MesesAdicionales__r
                            ORDER BY MesInicio__c ASC
                        )
                    FROM PorcentajeBaseReguladora__mdt
                    WHERE PeriodoAplicacionFin__c = NULL
                    ORDER BY PeriodoAplicacionInicio__c ASC
                    LIMIT 1
                ]
            );
        }

        return results;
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

    @AuraEnabled(cacheable=true)
    public static Boolean isMoreThanNDaysAgo(Date startDate, Integer days) {
        return startDate == null ? false : startDate.addDays(days) < System.today();
    }

    @AuraEnabled
    public static MailgunService.Response validateAddress(String email) {
        return MailgunService.validateAddress(email);
    }

    @AuraEnabled
    public static Boolean validatePhoneLegacy(String phone) {
        if (String.isEmpty(phone) || phoneBlackList.contains(phone)) {
            return false;
        }

        return Pattern.compile('^[\\+]?[(]?[0-9]{3}[)]?[-\\s\\.]?[0-9]{3}[-\\s\\.]?[0-9]{4,6}$')
                .matcher(phone)
                .find() || Pattern.compile('^(6|7|8|9)[0-9]{8}$').matcher(phone).find();
    }

    @AuraEnabled
    public static NeutrinoApiService.EmailValidationResponse validateEmail(String email) {
        return NeutrinoApiService.validateEmail(email);
    }

    @AuraEnabled
    public static NeutrinoApiService.PhoneValidationResponse validatePhone(String phone) {
        return NeutrinoApiService.validatePhone(phone, 'ES');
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

    @AuraEnabled(cacheable=true)
    public static Date getDaysFromToday(Integer days) {
        return days == null ? System.today() : System.today().addDays(days);
    }

    @AuraEnabled(cacheable=true)
    public static User getAsesor(Id interviewId) {
        if (String.isEmpty(interviewId)) {
            return new User();
        }

        List<CalculatorInterview__c> interviews = new List<CalculatorInterview__c>(
            [
                SELECT
                    Id,
                    OpportunityId__r.Owner.Email,
                    OpportunityId__r.Owner.FirstName,
                    OpportunityId__r.Owner.Title,
                    OpportunityId__r.Owner.Phone
                FROM CalculatorInterview__c
                WHERE
                    Id = :interviewId AND
                    OpportunityId__c != null
            ]
        );

        if (!interviews.isEmpty()) {
            return interviews[0].OpportunityId__r.Owner;
        }

        return new User();
    }

    @AuraEnabled(cacheable=true)
    public static List<Opportunity> getOpportunity(Id interviewId) {
        if (String.isBlank(interviewId)) {
            return new List<Opportunity>();
        }

        List<CalculatorInterview__c> interviews = new List<CalculatorInterview__c>(
            [
                SELECT
                    OpportunityId__c,
                    OpportunityId__r.Owner.FirstName,
                    OpportunityId__r.Owner.Phone,
                    OpportunityId__r.StageName
                FROM CalculatorInterview__c
                WHERE Id = :interviewId AND OpportunityId__c != null
            ]
        );

        if (!interviews.isEmpty()) {
            return new List<Opportunity>{ interviews[0].OpportunityId__r };
        }

        return new List<Opportunity>();
    }

    @AuraEnabled
    public static void updateInterview(CalculatorInterview__c ci) {
        Database.update(ci, false);

    }

    @AuraEnabled
    public static void updateBuyerPersonaInfo (CalculatorInterview__c ci) {
        Database.update(ci, false);
    }

    @AuraEnabled(cacheable=true)
    public static List<ActionCadenceTracker> getCadences(Id interviewId) {
        if (String.isBlank(interviewId)) {
            return new List<ActionCadenceTracker>();
        }

        List<CalculatorInterview__c> interviews = new List<CalculatorInterview__c>(
            [
                SELECT
                    OpportunityId__c
                FROM CalculatorInterview__c
                WHERE Id = :interviewId AND OpportunityId__c != null
            ]
        );

        if (interviews.isEmpty()) {
            return new List<ActionCadenceTracker>();
        }

        List<ActionCadenceTracker> cadences = new List<ActionCadenceTracker>(
            [
                SELECT Id
                FROM ActionCadenceTracker
                WHERE State = 'Running' AND RelatedToId = :interviews[0].OpportunityId__c
            ]
        );

        return cadences;
    }


    @AuraEnabled
    public static Account createAccountFromInterview(CalculatorInterview__c interview) {

        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{
                Account.SObjectType
            }
        );

        Account a = new Account(
            FirstName = interview.Nombre__c,
            LastName = interview.Apellidos__c,
            PersonEmail = interview.Email__c,
            PersonBirthdate = interview.FechaNacimiento__c,
            CRM2MC__pc = true,
            CRMtoMC__c = true,
            LifecycleStageHubspot__pc = 'lead',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                .get('PersonAccount')
                .getRecordTypeId(),
            Profession__pc = interview.Profesion__c,
            Phone = interview.Telefono__c,
            Province__pc = interview.Provincia__c,
            WorkSituation__pc = interview.SituacionLaboral__c,
            R_gimen_SS__c = interview.RegimenCotizado__c,
            ComunidadAutonoma__pc = GeoService.getAutonomousCommunity(interview.Provincia__c),
            Origen_de_la_oportunidad__pc = 'Calculadora IP'
        );

        switch on interview.BuyerPersona__c {
            when '01' {
                a.LeadScoringYearsCotizados__pc = interview.AnyosCotizados__c;
                a.LeadScoringYearsLast10__pc = interview.AnyosCotizadosUltimosDiez__c;
            }
            when '08' {
                a.LeadScoringYearsCotizados__pc = interview.AnyosCotizados__c;
                a.LeadScoringYearsLast10__pc = interview.AnyosCotizadosUltimosDiez__c;
            }
            when else {
            }
        }

        uow.registerNew(a);
        uow.commitWork();

        return a;
    }   

    @AuraEnabled
    public static Opportunity createOpportunityFromInterview(CalculatorInterview__c interview) {

        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{
                Opportunity.SObjectType
            }
        );

        Opportunity o = new Opportunity(
            Source__c = '01',
            Pricebook2Id = '01s0N0000034fVZQAY',
            BuyerPersona__c = interview.BuyerPersona__c,
            Name = 'IP ' + System.now().format('yyyy-MM-dd') + ' ' + interview.Apellidos__c,
            CloseDate = interview.Plazo__c == null ? System.today().addDays(7) : interview.Plazo__c.addDays(-1),
            StageName = 'Prospecting',
            RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName()
                .get('Valoracion')
                .getRecordTypeId(),
            UsualWork__c = interview.Profesion__c,
            MainDisease__c = interview.Limitacion__c,
            WorkingSituation__c = interview.SituacionLaboral__c,
            ResultadoIpt__c = interview.ResultadoIpt__c,
            ResultadoIpa__c = interview.ResultadoIpa__c,
            ResultadoGi__c = interview.ResultadoGi__c,
            GananciaTeoricaGranInvalidez__c = interview.GananciaTeoricaGranInvalidez__c,
            GananciaTeoricaPermanenteAbsoluta__c = interview.GananciaTeoricaPermanenteAbsoluta__c,
            GananciaTeoricaPermanenteTotal__c = interview.GananciaTeoricaPermanenteTotal__c,
            AccountId = interview.AccountId__c,
            Type = 'IP'
        );

        switch on interview.BuyerPersona__c {
            when '01' {
                o.DissabiltyCause__c = interview.Contingencia__c;
                o.SStype__c = interview.RegimenCotizado__c;
                o.YearsWorked__c = interview.AnyosCotizados__c;
                o.WorkedYearsLast10__c = interview.AnyosCotizadosUltimosDiez__c;
                o.SalarioBruto__c = interview.SalarioBrutoUtimoAnyo__c;
                o.FechaBajaMedica__c = interview.FechaBajaMedica__c;
                o.Regulatory_base__c = interview.BaseReguladora__c;
            }
            when '03' {
                o.DissabiltyCause__c = interview.Contingencia__c;
                o.SStype__c = interview.RegimenCotizado__c;
                o.ImportePensionReconocido__c = interview.ImportePensionReconocido__c;
                o.ActualIPGrade__c = interview.GradoIpReconocido__c;
            }
            when '04' {
                o.NotificationDate__c = interview.FechaIpReducida__c;
                o.ActualIPGrade__c = interview.GradoIpReconocido__c;
                o.OriginalIP__c = interview.GradoIpAnterior__c;
                o.ImportePensionReconocido__c = interview.ImportePensionReconocido__c;
                o.ImportePensionAnterior__c = interview.ImportePensionAnterior__c;
                o.FinePlazo__c = interview.Plazo__c;
                o.Regulatory_base__c = interview.BaseReguladora__c;
                o.TieneIpReconocida__c = interview.TieneIpReconocida__c;
            }
            when '08' {
                o.NotificationDate__c = interview.FechaIpDenegada__c;
                o.DissabiltyCause__c = interview.Contingencia__c;
                o.SStype__c = interview.RegimenCotizado__c;
                o.YearsWorked__c = interview.AnyosCotizados__c;
                o.WorkedYearsLast10__c = interview.AnyosCotizadosUltimosDiez__c;
                o.SalarioBruto__c = interview.SalarioBrutoUtimoAnyo__c;
                o.FechaBajaMedica__c = interview.FechaBajaMedica__c;
                o.Regulatory_base__c = interview.BaseReguladora__c;
                o.FinePlazo__c = interview.Plazo__c;
            }
            when '09' {
                o.NotificationDate__c = interview.FechaIpReconocida__c;
                o.ActualIPGrade__c = interview.GradoIpReconocido__c;
                o.FinePlazo__c = interview.Plazo__c;
                o.ImportePensionReconocido__c = interview.ImportePensionReconocido__c;
            }
            when '11' {
                o.DissabiltyCause__c = interview.Contingencia__c;
                o.SStype__c = interview.RegimenCotizado__c;
                o.YearsWorked__c = interview.AnyosCotizados__c;
                o.WorkedYearsLast10__c = interview.AnyosCotizadosUltimosDiez__c;
                o.SalarioBruto__c = interview.SalarioBrutoUtimoAnyo__c;
                o.FechaBajaMedica__c = interview.FechaBajaMedica__c;
                o.Regulatory_base__c = interview.BaseReguladora__c;
            }
            when else {
            }
        }
        uow.registerNew(o);
        uow.commitWork();

        return o;
    }

    @AuraEnabled()
    public static void declinedAssesmentActions(Id interviewId) {
        if (String.isBlank(interviewId)) {
            return;
        }

        List<CalculatorInterview__c> interviews = new List<CalculatorInterview__c>([
            SELECT Id, OpportunityId__c, Plazo__c
            FROM CalculatorInterview__c
            WHERE Id = :interviewId AND OpportunityId__c != null
        ]);

        if (interviews.isEmpty()) {
            return;
        }

        update new Opportunity(
            Id = interviews[0].OpportunityId__c,
            StageName = 'Closed Lost',
            Loss_Reason__c = '01',
            CloseDate = System.today(),
            FinePlazo__c = interviews[0].Plazo__c
        );
    }
}