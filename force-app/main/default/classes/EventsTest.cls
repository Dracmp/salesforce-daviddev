@isTest
private class EventsTest {

    @testSetup
    static void setup() {
        // Creamos un PersonAccount para todos los tests
        Account a = new Account(
            FirstName    = 'test',
            LastName     = 'test',
            RecordTypeId = Schema.SObjectType.Account
                               .getRecordTypeInfosByDeveloperName()
                               .get('PersonAccount').getRecordTypeId()
        );
        insert a;

        // Necesario para cargar las tarifas en memoria
        Counter_del2__c c = new Counter_del2__c(JUB__c = 1);
        insert c;
    }

    @isTest
    static void setContractDataTest() {
        Account acct = [SELECT Id FROM Account LIMIT 1];
        Event e = new Event(
            Subject       = 'Estudio de jubilación PREM40',
            StartDateTime = System.now(),
            EndDateTime   = System.now().addHours(1),
            WhatId        = acct.Id
        );
        // Desactivamos solo el trigger de asignar cadencias en Account
        MetadataTriggerHandler.bypass('Accounts.AssignToCadence');
        insert e;
        System.assertEquals(1, [SELECT count() FROM Opportunity]);
    }

    @isTest
    static void testUpdateAccountsForNewContracts() {
        Account a = new Account(
            FirstName                 = 'X',
            LastName                  = 'Y',
            RecordTypeId              = Schema.SObjectType.Account
                                           .getRecordTypeInfosByDeveloperName()
                                           .get('PersonAccount').getRecordTypeId(),
            LifecycleStageHubspot__pc = 'lead',
            CRM2MC__pc                = false,
            CRMtoMC__c                = false
        );
        insert a;

        Event e = new Event(
            Subject       = 'Algo',
            StartDateTime = System.now(),
            EndDateTime   = System.now().addHours(1),
            WhatId        = a.Id
        );
        insert e;

        EventService.updateAccountsForNewContracts(new Map<Id,Event>{ e.Id => e });

        a = [SELECT LifecycleStageHubspot__pc, CRM2MC__pc, CRMtoMC__c FROM Account WHERE Id = :a.Id];
        System.assertEquals('customer', a.LifecycleStageHubspot__pc);
        System.assert(a.CRM2MC__pc);
        System.assert(a.CRMtoMC__c);
    }

    @isTest
    static void testLinkOpportunities() {
        Account a = [SELECT Id, PersonContactId FROM Account LIMIT 1];
        Opportunity o = new Opportunity(
            Name          = 'LinkTest',
            StageName     = 'Analysing',
            CloseDate     = Date.today(),
            Pricebook2Id  = Test.getStandardPricebookId(),
            RecordTypeId  = Schema.SObjectType.Opportunity
                               .getRecordTypeInfosByDeveloperName()
                               .get('Valoracion').getRecordTypeId(),
            AccountId     = a.Id
        );
        insert o;

        Event e = new Event(
            WhoId         = a.PersonContactId,
            OwnerId       = UserInfo.getUserId(),
            Subject       = 'Cita',
            StartDateTime = System.now(),
            EndDateTime   = System.now().addHours(1)
        );
        insert e;

        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ Account.SObjectType, Opportunity.SObjectType }
        );
        e = [SELECT Id, WhoId, OwnerId FROM Event WHERE Id = :e.Id];
        EventService.linkOpportunities(new List<Event>{ e }, uow);
        uow.commitWork();

        o = [SELECT StageName, Responsible__c, OwnerId FROM Opportunity WHERE Id = :o.Id];
        System.assertEquals('Negotiating', o.StageName);
        System.assertEquals(o.OwnerId, o.Responsible__c);
    }

    @isTest
    static void testGetServiceTypeDefault() {
        Event none = new Event(Subject = 'Nada que ver');
        System.assertEquals(null, EventService.getServiceType(none));
        System.assertEquals(null, EventService.getTarifa(none));
        System.assertEquals(null, EventService.setOpportunityProduct(null).PricebookEntryId);
    }

    // --------------------------------------------------
    // Ejercitamos insertContractsData para cada ServiceType
    // --------------------------------------------------

    private static void runInsertContractsDataAndAssert(
        String subject,
        String expectedClase,
        String expectedServiceType
    ) {
        // **IMPORTANTE**: deshabilito el trigger que lanza insertContractsData automáticamente
        MetadataTriggerHandler.bypass('Events.SetContractData');

        Account a = [SELECT Id, PersonContactId, OwnerId, LastName FROM Account LIMIT 1];

        Event e = new Event(
            Subject       = subject,
            WhatId        = a.Id,
            OwnerId       = UserInfo.getUserId(),
            StartDateTime = System.now(),
            EndDateTime   = System.now().addHours(1)
        );
        insert e;

        Test.startTest();
            EventService.insertContractsData(new Map<Id,Event>{ e.Id => e });
        Test.stopTest();

        // Ahora solo habrá UNA única creación por nuestra llamada manual
        RevisoPedido__c pedido = [
            SELECT Clase_Servicio__c
            FROM RevisoPedido__c
            WHERE Oportunidad__c != null
            LIMIT 1
        ];
        System.assertEquals(expectedClase, pedido.Clase_Servicio__c);

        Services__c serv = [
            SELECT Service_Type__c
            FROM Services__c
            WHERE Account__c = :a.Id
            LIMIT 1
        ];
        System.assertEquals(expectedServiceType, serv.Service_Type__c);

        // limpio para el siguiente caso
        delete new List<SObject>{ pedido, serv };
    }

    @isTest static void testInsertContractsData_JubilacionEstudio() {
        runInsertContractsDataAndAssert(
            'Estudio de jubilación PREM40',
            'Estudio',
            'Jubilación'
        );
    }
    @isTest static void testInsertContractsData_JubilacionCalculo() {
        runInsertContractsDataAndAssert(
            'Estudio y cálculo de jubilación ECBCN',
            'Cálculo',
            'Jubilación'
        );
    }
    @isTest static void testInsertContractsData_JubilacionPresentacion() {
        runInsertContractsDataAndAssert(
            'Estudio, cálculo y presentación de jubilación ECPMAD',
            'Presentación',
            'Jubilación'
        );
    }
    @isTest static void testInsertContractsData_Consultoria() {
        runInsertContractsDataAndAssert(
            'Consultoría Privada XYZ',
            'CP',
            'CP'
        );
    }
    @isTest static void testInsertContractsData_Compatibilidad() {
        runInsertContractsDataAndAssert(
            'Compatibilidad incapacidad con trabajo',
            'Compatibilidad',
            'Compatibilidad IP - trabajo'
        );
    }
    @isTest static void testInsertContractsData_RevisionOficio() {
        runInsertContractsDataAndAssert(
            'revisión de oficio urgente',
            'Revisión',
            'Revisión grado oficio INSS'
        );
    }
}