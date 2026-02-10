@isTest
private class ServiceServiceTest {
    private static final Id PERSON_ACCOUNT_RT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId();
    private static final Id OPPORTUNITY_VALORACION_RT = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Valoracion').getRecordTypeId();

    @testSetup
    static void setup() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        Counter_del2__c counter = Counter_del2__c.getOrgDefaults();
        if (counter == null) {
            counter = new Counter_del2__c(SetupOwnerId = UserInfo.getOrganizationId());
        }
        counter.Archivo__c = 1;
        counter.CI__c = 1;
        counter.COMPA__c = 1;
        counter.CO__c = 1;
        counter.CP__c = 1;
        counter.JUB__c = 1;
        counter.LA__c = 1;
        counter.RO__c = 1;
        counter.SS__c = 1;
        upsert counter;

        User owner = new User(
            Alias               = 'svcusr',
            Email               = 'svcusr@example.com',
            EmailEncodingKey    = 'UTF-8',
            LastName            = 'Owner',
            LanguageLocaleKey   = 'en_US',
            LocaleSidKey        = 'en_US',
            ProfileId           = p.Id,
            TimeZoneSidKey      = 'Europe/Madrid',
            Username            = 'svcusr+' + System.currentTimeMillis() + '@example.com'
        );
        insert owner;

        Account account = new Account(
            FirstName       = 'Ana',
            LastName        = 'Gomez',
            PersonEmail     = 'ana.gomez@example.com',
            Province__pc    = '08',
            RecordTypeId    = PERSON_ACCOUNT_RT
        );
        insert account;

        Contrario__c contrario = new Contrario__c(Name = 'Contrario Demo');
        insert contrario;

        Opportunity opportunity = new Opportunity(
            Name                        = 'Oportunidad Marta',
            AccountId                   = account.Id,
            StageName                   = 'Prospecting',
            CloseDate                   = System.today(),
            BuyerPersona__c             = '05',
            Responsible__c              = owner.Id,
            OwnerId                     = owner.Id,
            RecordTypeId                = OPPORTUNITY_VALORACION_RT,
            DissmisalDate__c            = System.today(),
            Contrario__c                = contrario.Id,
            policy_number__c            = 'POL-123'
        );
        insert opportunity;

        Services__c service = new Services__c(
            Name                = 'Service Seed',
            Account__c          = account.Id,
            Oportunidad__c      = opportunity.Id,
            Service_Type__c     = 'Despido',
            Proceso_ventas__c   = 'Valoración',
            PricingModel__c     = 'Tarifa Fija',
            Precio__c           = 1200,
            Payments__c         = 3,
            ScheduledDate__c    = System.today(),
            Contrario__c        = contrario.Id,
            PaymentMethod__c    = '01'
        );
        insert service;
    }

    @isTest
    static void createRecords_createsDisabilityCaseWithPendingPayments() {
        Services__c baseService = [
            SELECT Account__c,
                Oportunidad__r.Responsible__c
            FROM Services__c
            LIMIT 1
        ];

        Account account = [
            SELECT Id, Province__pc
            FROM Account
            WHERE Id = :baseService.Account__c
            LIMIT 1
        ];

        User owner = [
            SELECT Id
            FROM User
            WHERE Id = :baseService.Oportunidad__r.Responsible__c
            LIMIT 1
        ];

        Opportunity disabilityOpp = new Opportunity(
            Name                = 'Oportunidad IP Extra',
            AccountId           = account.Id,
            StageName           = 'Prospecting',
            CloseDate           = System.today(),
            BuyerPersona__c     = '01',
            Responsible__c      = owner.Id,
            OwnerId             = owner.Id,
            RecordTypeId        = OPPORTUNITY_VALORACION_RT
        );
        insert disabilityOpp;

        Services__c disabilityService = new Services__c(
            Name                = 'Servicio IP Extra',
            Account__c          = account.Id,
            Oportunidad__c      = disabilityOpp.Id,
            Service_Type__c     = 'Discapacidad',
            Proceso_ventas__c   = 'Valoración',
            PricingModel__c     = 'Tarifa Fija',
            Precio__c           = 800,
            Payments__c         = 2,
            ScheduledDate__c    = System.today(),
            PaymentMethod__c    = '02'
        );
        insert disabilityService;

        Test.startTest();
        ServiceService.createRecords(new Set<Id>{ disabilityService.Id });
        Test.stopTest();

        CaseRecord__c disabilityCase = [
            SELECT Opportunity__c, RecordType.DeveloperName, SSDisabilityPhases__c
            FROM CaseRecord__c
            WHERE Opportunity__c = :disabilityOpp.Id
            LIMIT 1
        ];

        RevisoPedido__c pedido = [
            SELECT Oportunidad__c, Clase_Servicio__c
            FROM RevisoPedido__c
            WHERE Oportunidad__c = :disabilityOpp.Id
            LIMIT 1
        ];

        List<Payment__c> payments = [
            SELECT Status__c
            FROM Payment__c
            WHERE Service__c = :disabilityService.Id
        ];

        Boolean paymentsPending = payments.size() == 2;
        for (Payment__c paymentRecord : payments) {
            paymentsPending = paymentsPending && paymentRecord.Status__c == '01';
        }

        Boolean disabilityFlowCovered =
            disabilityCase.RecordType.DeveloperName == 'SSDisability' &&
            disabilityCase.SSDisabilityPhases__c == null &&
            pedido.Clase_Servicio__c == 'IP' &&
            paymentsPending;

        System.assert(disabilityFlowCovered, 'Disability persona should create SS case, IP pedido, and pending payments.');
    }

    @isTest
    static void createRecords_createsRevisionCasesForPersonas03And04() {
        Services__c baseService = [
            SELECT Account__c,
                Oportunidad__r.Responsible__c
            FROM Services__c
            LIMIT 1
        ];

        Account account = [
            SELECT Id
            FROM Account
            WHERE Id = :baseService.Account__c
            LIMIT 1
        ];

        User owner = [
            SELECT Id
            FROM User
            WHERE Id = :baseService.Oportunidad__r.Responsible__c
            LIMIT 1
        ];

        Opportunity opp04 = new Opportunity(
            Name                = 'Oportunidad Persona 04',
            AccountId           = account.Id,
            StageName           = 'Prospecting',
            CloseDate           = System.today(),
            BuyerPersona__c     = '04',
            Responsible__c      = owner.Id,
            OwnerId             = owner.Id,
            RecordTypeId        = OPPORTUNITY_VALORACION_RT
        );

        Opportunity opp03 = new Opportunity(
            Name                = 'Oportunidad Persona 03',
            AccountId           = account.Id,
            StageName           = 'Prospecting',
            CloseDate           = System.today(),
            BuyerPersona__c     = '03',
            Responsible__c      = owner.Id,
            OwnerId             = owner.Id,
            RecordTypeId        = OPPORTUNITY_VALORACION_RT
        );

        insert new List<Opportunity>{ opp04, opp03 };

        Services__c service04 = new Services__c(
            Name                = 'Servicio Persona 04',
            Account__c          = account.Id,
            Oportunidad__c      = opp04.Id,
            Service_Type__c     = 'Discapacidad',
            Proceso_ventas__c   = 'Valoración',
            PricingModel__c     = 'Tarifa Fija',
            Precio__c           = 700,
            Payments__c         = 0
        );

        Services__c service03 = new Services__c(
            Name                = 'Servicio Persona 03',
            Account__c          = account.Id,
            Oportunidad__c      = opp03.Id,
            Service_Type__c     = 'Discapacidad',
            Proceso_ventas__c   = 'Valoración',
            PricingModel__c     = 'Tarifa Fija',
            Precio__c           = 650,
            Payments__c         = 0
        );

        insert new List<Services__c>{ service04, service03 };

        Test.startTest();
        ServiceService.createRecords(new Set<Id>{ service04.Id });
        ServiceService.createRecords(new Set<Id>{ service03.Id });
        Test.stopTest();

        Map<Id, CaseRecord__c> caseByOpp = new Map<Id, CaseRecord__c>([
            SELECT Opportunity__c, RecordType.DeveloperName, CauseOfDisability__c
            FROM CaseRecord__c
            WHERE Opportunity__c IN :new Set<Id>{ opp04.Id, opp03.Id }
        ]);

        Map<Id, RevisoPedido__c> pedidoByOpp = new Map<Id, RevisoPedido__c>([
            SELECT Oportunidad__c, Clase_Servicio__c
            FROM RevisoPedido__c
            WHERE Oportunidad__c IN :new Set<Id>{ opp04.Id, opp03.Id }
        ]);

        Set<String> pedidoClasses = new Set<String>();
        for (RevisoPedido__c pedidoValue : pedidoByOpp.values()) {
            String normalized = pedidoValue.Clase_Servicio__c == null ?
                null :
                pedidoValue.Clase_Servicio__c.trim();
            if (normalized != null) {
                pedidoClasses.add(normalized);
            }
        }

        Boolean revisionCasesCovered =
            caseByOpp.size() == 2 &&
            pedidoClasses.size() == 1 &&
            pedidoClasses.contains('IP');

        System.assert(
            revisionCasesCovered,
            'Expected cases for personas 03/04. caseCount=' + caseByOpp.size() +
            ', pedidoCount=' + pedidoByOpp.size()
        );
    }

    @isTest
    static void createRecords_createsRelatedCaseAndPedido() {
        Services__c seededService = [
            SELECT Id, Oportunidad__c
            FROM Services__c
            LIMIT 1
        ];

        Test.startTest();
        ServiceService.createRecords(new Set<Id>{ seededService.Id });
        Test.stopTest();

        CaseRecord__c caseRecord = [
            SELECT Id, Opportunity__c, Lawyer__c, RecordType.DeveloperName
            FROM CaseRecord__c
            WHERE Opportunity__c = :seededService.Oportunidad__c
            LIMIT 1
        ];

        RevisoPedido__c pedido = [
            SELECT Id, Expediente__c, Oportunidad__c, Precio__c
            FROM RevisoPedido__c
            WHERE Oportunidad__c = :seededService.Oportunidad__c
            LIMIT 1
        ];

        Services__c refreshedService = [
            SELECT Id, Precio__c
            FROM Services__c
            WHERE Id = :seededService.Id
        ];

        Boolean relationshipsOk =
            seededService.Oportunidad__c == caseRecord.Opportunity__c &&
            'LaborDismissal' == caseRecord.RecordType.DeveloperName &&
            caseRecord.Id == pedido.Expediente__c &&
            pedido.Precio__c == refreshedService.Precio__c;

        System.assert(relationshipsOk, 'CaseRecord or Pedido fields do not match the expected values.');
    }

    @isTest
    static void setName_populatesServiceFriendlyName() {
        Opportunity opportunity = [
            SELECT Id, Account.LastName
            FROM Opportunity
            LIMIT 1
        ];

        Services__c draftService = new Services__c(
            Service_Type__c = 'Despido',
            Oportunidad__c = opportunity.Id
        );

        ServiceService.setName(new List<Services__c>{ draftService });

        Boolean nameIsFormatted =
            draftService.Name != null &&
            draftService.Name.startsWith('Despido ') &&
            draftService.Name.contains(opportunity.Account.LastName);

        System.assert(nameIsFormatted, 'Service name is not correctly formatted.');
    }

    @isTest
    static void setFee_respectsPricingModel() {
        Services__c percentageService = new Services__c(
            Service_Type__c = 'Despido',
            PricingModel__c = 'Porcentaje a Resultado'
        );

        Services__c fixedService = new Services__c(
            Service_Type__c = 'Despido',
            PricingModel__c = 'Tarifa Fija',
            Descuento__c = 'Sin descuento'
        );

        ServiceService.setFee(new List<Services__c>{ percentageService, fixedService });

        Boolean feesAppliedCorrectly =
            percentageService.Precio__c == 0 &&
            percentageService.Tarifa__c == 0 &&
            fixedService.Precio__c != null &&
            fixedService.Tarifa__c != null;

        System.assert(feesAppliedCorrectly, 'Fee calculation did not yield the expected values.');
    }

    @isTest
    static void setTemplateText_generatesContractContent() {
        Opportunity opportunity = [
            SELECT Id, Account.LastName
            FROM Opportunity
            LIMIT 1
        ];

        Contrario__c contrario = [
            SELECT Id, Name
            FROM Contrario__c
            LIMIT 1
        ];

        Services__c templateService = new Services__c(
            Oportunidad__c = opportunity.Id,
            Service_Type__c = 'Despido',
            PricingModel__c = 'Tarifa Fija',
            Precio__c = 1500,
            Contrario__c = contrario.Id
        );

        ServiceService.setTemplateText(new List<Services__c>{ templateService });

        Boolean templateGenerated =
            templateService.DateContract__c == System.today() &&
            String.isNotBlank(templateService.Honorarios_iniciales__c) &&
            String.isNotBlank(templateService.Honorarios_finales__c) &&
            String.isNotBlank(templateService.Objeto_del_contrato__c) &&
            !templateService.Honorarios_iniciales__c.contains('{Precio}') &&
            !templateService.Objeto_del_contrato__c.contains('{DissmisalDate}') &&
            !templateService.Objeto_del_contrato__c.contains('{ContrarioName}');

        System.assert(templateGenerated, 'Template text fields were not populated or placeholders remain unresolved.');
    }

    @isTest
    static void setPaymentPlanText_distributesInstallments() {
        Services__c installmentService = new Services__c(
            ScheduledDate__c = Date.newInstance(2024, 1, 15),
            Payments__c = 3,
            Precio__c = 900
        );

        ServiceService.setPaymentPlanText(new List<Services__c>{ installmentService });

        Boolean paymentPlanReady =
            String.isNotBlank(installmentService.PaymentMethodText__c) &&
            installmentService.PaymentMethodText__c.contains('1er pago') &&
            installmentService.PaymentMethodText__c.split('\n').size() == 3;

        System.assert(paymentPlanReady, 'Payment plan text is incomplete or missing expected installments.');
    }

    @isTest
    static void getDiscounts_returnsPicklistMetadata() {
        Map<String, String> discounts = ServiceService.getDiscounts();
        Boolean discountsAvailable = discounts != null && !discounts.isEmpty();

        System.assert(discountsAvailable, 'Discount picklist metadata should return at least one entry.');
    }

    @isTest
    static void setTemplateText_handlesMultiplePersonas() {
        Services__c baseService = [
            SELECT Account__c,
                Oportunidad__c,
                Contrario__c,
                Oportunidad__r.Responsible__c
            FROM Services__c
            LIMIT 1
        ];

        Account account = [
            SELECT Id
            FROM Account
            WHERE Id = :baseService.Account__c
            LIMIT 1
        ];

        User owner = [
            SELECT Id
            FROM User
            WHERE Id = :baseService.Oportunidad__r.Responsible__c
            LIMIT 1
        ];

        Contrario__c contrario = [
            SELECT Id, Name
            FROM Contrario__c
            WHERE Id = :baseService.Contrario__c
            LIMIT 1
        ];

        Opportunity baseDespido = [
            SELECT Id
            FROM Opportunity
            WHERE Id = :baseService.Oportunidad__c
            LIMIT 1
        ];

        List<Opportunity> extraOpportunities = new List<Opportunity>{
            new Opportunity(
                Name            = 'Oportunidad Manuel',
                AccountId       = account.Id,
                StageName       = 'Prospecting',
                CloseDate       = System.today(),
                BuyerPersona__c = '04',
                Responsible__c  = owner.Id,
                OwnerId         = owner.Id,
                RecordTypeId    = OPPORTUNITY_VALORACION_RT
            ),
            new Opportunity(
                Name            = 'Oportunidad Montse',
                AccountId       = account.Id,
                StageName       = 'Prospecting',
                CloseDate       = System.today(),
                BuyerPersona__c = '09',
                Responsible__c  = owner.Id,
                OwnerId         = owner.Id,
                RecordTypeId    = OPPORTUNITY_VALORACION_RT
            ),
            new Opportunity(
                Name            = 'Oportunidad Pablo',
                AccountId       = account.Id,
                StageName       = 'Prospecting',
                CloseDate       = System.today(),
                BuyerPersona__c = '03',
                Responsible__c  = owner.Id,
                OwnerId         = owner.Id,
                RecordTypeId    = OPPORTUNITY_VALORACION_RT
            ),
            new Opportunity(
                Name            = 'Oportunidad Encarna',
                AccountId       = account.Id,
                StageName       = 'Prospecting',
                CloseDate       = System.today(),
                BuyerPersona__c = '02',
                Responsible__c  = owner.Id,
                OwnerId         = owner.Id,
                RecordTypeId    = OPPORTUNITY_VALORACION_RT
            ),
            new Opportunity(
                Name            = 'Oportunidad Esther',
                AccountId       = account.Id,
                StageName       = 'Prospecting',
                CloseDate       = System.today(),
                BuyerPersona__c = '10',
                Responsible__c  = owner.Id,
                OwnerId         = owner.Id,
                RecordTypeId    = OPPORTUNITY_VALORACION_RT
            ),
            new Opportunity(
                Name                = 'Oportunidad Miguel',
                AccountId           = account.Id,
                StageName           = 'Prospecting',
                CloseDate           = System.today(),
                BuyerPersona__c     = '06',
                Responsible__c      = owner.Id,
                OwnerId             = owner.Id,
                RecordTypeId        = OPPORTUNITY_VALORACION_RT,
                Contrario__c        = contrario.Id,
                policy_number__c    = 'POL-606'
            ),
            new Opportunity(
                Name            = 'Oportunidad Generica',
                AccountId       = account.Id,
                StageName       = 'Prospecting',
                CloseDate       = System.today(),
                BuyerPersona__c = '01',
                Responsible__c  = owner.Id,
                OwnerId         = owner.Id,
                RecordTypeId    = OPPORTUNITY_VALORACION_RT
            )
        };

        insert extraOpportunities;

        Map<String, Opportunity> opportunityByPersona = new Map<String, Opportunity>();
        for (Opportunity insertedOpp : extraOpportunities) {
            opportunityByPersona.put(insertedOpp.BuyerPersona__c, insertedOpp);
        }
        opportunityByPersona.put('05', baseDespido);

        Map<String, String> serviceTypeByPersona = new Map<String, String>{
            '04' => 'IP',
            '09' => 'Discapacidad',
            '03' => 'Discapacidad',
            '02' => 'IT - Alta médica',
            '10' => 'Discapacidad',
            '06' => 'Seguro de vida',
            '01' => 'Discapacidad',
            '05' => 'Despido'
        };

        List<Services__c> templateServices = new List<Services__c>();
        Map<String, Services__c> serviceByPersona = new Map<String, Services__c>();

        for (String persona : opportunityByPersona.keySet()) {
            Services__c serviceRecord = new Services__c(
                Oportunidad__c    = opportunityByPersona.get(persona).Id,
                Service_Type__c   = serviceTypeByPersona.get(persona),
                Proceso_ventas__c = 'Valoración',
                PricingModel__c   = persona == '05' ? 'Porcentaje a Resultado' : 'Tarifa Fija',
                Precio__c         = 1000,
                Contrario__c      = persona == '06' ? contrario.Id : null,
                Payments__c       = 1,
                ScheduledDate__c  = System.today()
            );

            if (persona == '05') {
                serviceRecord.SuccessPercentage__c = 0.15;
            }

            templateServices.add(serviceRecord);
            serviceByPersona.put(persona, serviceRecord);
        }

        ServiceService.setTemplateText(templateServices);

        Decimal martaSuccessPercentage = serviceByPersona.get('05').SuccessPercentage__c;
        String expectedSuccessPercentageText = '';
        if (martaSuccessPercentage != null) {
            Decimal percentValue = martaSuccessPercentage * 100;
            expectedSuccessPercentageText = percentValue.stripTrailingZeros().toPlainString() + '%';
        }
        String expectedMartaFinalFees = System.Label.HonorariosFinalesMarta_Resultado.replace('{SuccessPercentage}', expectedSuccessPercentageText);

        Boolean templatesOk = true;
        for (Services__c serviceInstance : templateServices) {
            Boolean perServiceOk =
                serviceInstance.DateContract__c == System.today() &&
                String.isNotBlank(serviceInstance.Honorarios_iniciales__c) &&
                String.isNotBlank(serviceInstance.Honorarios_finales__c) &&
                String.isNotBlank(serviceInstance.Objeto_del_contrato__c) &&
                !serviceInstance.Honorarios_iniciales__c.contains('{') &&
                !serviceInstance.Objeto_del_contrato__c.contains('{');
            templatesOk = templatesOk && perServiceOk;
        }

        Services__c martaResultado = serviceByPersona.get('05');
        Services__c miguel = serviceByPersona.get('06');

        templatesOk =
            templatesOk &&
            martaResultado.Honorarios_iniciales__c == System.Label.HonorariosInicialesMarta_Resultado &&
            martaResultado.Honorarios_finales__c == expectedMartaFinalFees &&
            serviceByPersona.get('02').Honorarios_finales__c == System.Label.HonorariosFinalesEncarna &&
            serviceByPersona.get('10').Honorarios_finales__c == System.Label.HonorariosFinalesEsther &&
            miguel.Objeto_del_contrato__c.contains('POL-606') &&
            miguel.Objeto_del_contrato__c.contains(contrario.Name);

        System.assert(templatesOk, 'Template text generation failed for one or more buyer personas.');
    }
}