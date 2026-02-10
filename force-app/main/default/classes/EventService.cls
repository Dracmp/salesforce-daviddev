public class EventService {
    public static Map<String, TarifaServicio__mdt> tarifas = new Map<String, TarifaServicio__mdt>();
    public static RevisoPedidoService.RevisoPedidoServiceInterface pedidoSrv = new RevisoPedidoService.RevisoPedidoServiceImpl();
    public static PaymentService.PaymentServiceInterface paymentSrv = new PaymentService.PaymentServiceImpl();
    
    static {
        for (TarifaServicio__mdt md : TarifaServicio__mdt.getAll().values()) {
            tarifas.put(md.DeveloperName, md);
        }
    }
    
    public enum ServiceType {
        JUBILACION_ESTUDIO,
        JUBILACION_CALCULO,
        JUBILACION_PRESENTACION,
        CONSULTORIA,
        COMPATIBILIDAD_TRABAJO,
        REVISION_OFICIO
    }
    
    private static List<User> API_USER = new List<User>([SELECT Id FROM User WHERE Name = 'API' AND IsActive = TRUE]);
    
    public static void updateAccountsForNewContracts(Map<Id, Event> events) {
        Map<Id, Account> accounts = new Map<Id, Account>();
        
        for (Event e : [
            SELECT Id, AccountId, Account.CRM2MC__pc, Account.CRMtoMC__c, Account.LifecycleStageHubspot__pc
            FROM Event
            WHERE Id IN :events.keySet() AND AccountId != NULL
        ]) {
            if (e.Account.LifecycleStageHubspot__pc != 'customer') {
                if (accounts.containsKey(e.AccountId)) {
                    //accounts.get(e.AccountId).LeadStatus__pc = '[Customer] - Cliente - Consultoría Privada';
                    accounts.get(e.AccountId).LifecycleStageHubspot__pc = 'customer';
                } else {
                    accounts.put(
                        e.AccountId,
                    new Account(
                        Id = e.AccountId,
                    //LeadStatus__pc = '[Customer] - Cliente - Consultoría Privada',
                    LifecycleStageHubspot__pc = 'customer'
                        )
                        );
                }
            }
            
            if (!e.Account.CRM2MC__pc || !e.Account.CRMtoMC__c) {
                if (accounts.containsKey(e.AccountId)) {
                    accounts.get(e.AccountId).CRM2MC__pc = true;
                    accounts.get(e.AccountId).CRMtoMC__c = true;
                } else {
                    accounts.put(e.AccountId, new Account(Id = e.AccountId, CRM2MC__pc = true, CRMtoMC__c = true));
                }
            }
        }
        
        update accounts.values();
    }
    
    public static void insertContractsData(Map<Id, Event> events) {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
        new List<Schema.SObjectType>{
            Opportunity.SObjectType,
            OpportunityLineItem.SObjectType,
            Services__c.SObjectType,
            CaseRecord__c.SObjectType,
            RevisoPedido__c.SObjectType,
            Event.SObjectType,
            Task.SObjectType,
            Payment__c.SObjectType
        }
        );
        
        List<Event> calendlyEvents = new List<Event>(
            [
                SELECT
                    Id,
                    AccountId,
                    OwnerId,
                    Province__c,
                    Subject,
                    StartDateTime,
                    Account.CampmanyPremiumUser__pc,
                    Account.LastName,
                    Account.OwnerId,
                    Account.PersonContactId,
                    Account.Plan_de_Premium__c,
                    Account.Province__pc
                FROM Event
                WHERE Id IN :events.keySet()
            ]
            );
        
        Set<Id> accountIds = new Set<Id>();
        
        for (Event e : calendlyEvents) {
            if (String.isNotBlank(e.AccountId)) {
                accountIds.add(e.AccountId);
            }
        }
        
        Map<Id, List<Opportunity>> opportunitiesByAccountId = new Map<Id, List<Opportunity>>();
        
        for (Opportunity o : [
            SELECT Id, AccountId, (SELECT Id, Product2.Name FROM OpportunityLineItems)
            FROM Opportunity
            WHERE AccountId IN :accountIds AND IsClosed = FALSE
        ]) {
            if (opportunitiesByAccountId.containsKey(o.AccountId)) {
                opportunitiesByAccountId.get(o.AccountId).add(o);
                continue;
            }
            
            opportunitiesByAccountId.put(o.AccountId, new List<Opportunity>{ o });
        }
        
        for (Event e : calendlyEvents) {
            Opportunity o = new Opportunity(StageName = 'Closed Won');
            
            if (opportunitiesByAccountId.containsKey(e.AccountId)) {
                setOpportunityFields(e, opportunitiesByAccountId.get(e.AccountId), o);
            } else {
                setOpportunityFields(e, new List<Opportunity>(), o);
            }
            
            Services__c s = new Services__c(
                Tarifa__c = getTarifa(e),
            Account__c = e.AccountId,
            Proceso_ventas__c = 'Contratación online',
            Asesor__c = e.Account.OwnerId,
            Abogado__c = e.OwnerId
                );
            
            // pedido
            /* RevisoPedido__c p = new RevisoPedido__c(
            Departamento__c = AccountService.getDepartment(e.Account.Province__pc),
            Precio__c = s.Tarifa__c,
            Asesor__c = e.Account.OwnerId,
            OwnerId = e.OwnerId,
            Abogado__c = e.OwnerId,
            PersonAccount__c = e.Account.PersonContactId,
            Fecha_pedido__c = System.today()
                ); */
                
            RevisoPedidoService.CreationRevisoDTO dto = new RevisoPedidoService.CreationRevisoDTO();
            dto.accountId        = e.AccountId;
            dto.precio           = s.Tarifa__c;
            dto.asesorId         = e.Account.OwnerId;
            dto.ownerId          = e.OwnerId;           // fallback si no hay asesor
            dto.abogadoId        = e.OwnerId;
            dto.personAccountId  = e.Account.PersonContactId;
            dto.fechaPedido      = System.today();
            dto.provincia        = e.Account.Province__pc;
            
            // Se construye **sin DML** para poder registrarlo en el Unit-Of-Work
            RevisoPedido__c p = pedidoSrv.newPedido(dto);
            
            /*       Payment__c payment = new Payment__c(
            PaymentAmount__c = p.Precio__c,
            Account__c = e.Account.Id,
            PaymentDate__c = System.today(),
            Status__c = '01'
                );
             */
            
            PaymentService.PaymentDTO payDto = new PaymentService.PaymentDTO();
            payDto.accountId   = e.AccountId;
            payDto.amount      = p.Precio__c;
            payDto.paymentDate = System.today();
            payDto.status      = '01';          // pendiente
            
            // Construimos el Payment__c SIN DML para poder usar el Unit-Of-Work
            Payment__c payment = paymentSrv.newPayment(payDto);
            
            // expediente
            CaseRecord__c exp = new CaseRecord__c(Cliente__c = e.AccountId, Lawyer__c = e.OwnerId);
            
            Datetime activityDateTime = e.StartDateTime.addDays(7);
            
            Task t = new Task(
                OwnerId = e.OwnerId,
            ActivityDate = Date.newInstance(
                activityDateTime.year(),
            activityDateTime.month(),
            activityDateTime.day()
                )
                );
            
            switch on getServiceType(e) {
                when JUBILACION_ESTUDIO {
                    if (String.isBlank(o.Id)) {
                        o.Name = e.Account.CampmanyPremiumUser__pc == 'Active'
                            ? 'Premium S. Jubilación estudio ' +
                            System.now().format('yyyy-MM-dd') +
                            ' ' +
                            e.Account.LastName
                            : 'S. Jubilación estudio ' + System.now().format('yyyy-MM-dd') + ' ' + e.Account.LastName;
                    }
                    exp.RecordTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName()
                        .get('Jubilaci_n')
                        .getRecordTypeId();
                    p.Name = 'Estudio ' + e.Account.LastName + ' ' + System.now().format('yyyy-MM-dd');
                    p.Clase_Servicio__c = 'Estudio';
                    p.SituacionPago__c = 'Cobrado';
                    s.Service_Type__c = 'Jubilación';
                    t.Subject = 'Entregar informe jubilación estudio ' + e.Account.LastName;
                }
                when JUBILACION_CALCULO {
                    if (String.isBlank(o.Id)) {
                        o.Name = e.Account.CampmanyPremiumUser__pc == 'Active'
                            ? 'Premium S. Jubilación Cálculo ' +
                            System.now().format('yyyy-MM-dd') +
                            ' ' +
                            e.Account.LastName
                            : 'S. Jubilación Cálculo ' + System.now().format('yyyy-MM-dd') + ' ' + e.Account.LastName;
                    }
                    p.Name = 'Cálculo ' + e.Account.LastName + ' ' + System.now().format('yyyy-MM-dd');
                    exp.RecordTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName()
                        .get('Jubilaci_n')
                        .getRecordTypeId();
                    s.Service_Type__c = 'Jubilación';
                    p.Clase_Servicio__c = 'Cálculo';
                    p.SituacionPago__c = 'Cobrado';
                    t.Subject = 'Entregar informe jubilación cálculo ' + e.Account.LastName;
                }
                when JUBILACION_PRESENTACION {
                    if (String.isBlank(o.Id)) {
                        o.Name = e.Account.CampmanyPremiumUser__pc == 'Active'
                            ? 'Premium S. Jubilación Presentación ' +
                            System.now().format('yyyy-MM-dd') +
                            ' ' +
                            e.Account.LastName
                            : 'S. Jubilación Presentación ' +
                            System.now().format('yyyy-MM-dd') +
                            ' ' +
                            e.Account.LastName;
                    }
                    p.Name = 'Presentación ' + e.Account.LastName + ' ' + System.now().format('yyyy-MM-dd');
                    exp.RecordTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName()
                        .get('Jubilaci_n')
                        .getRecordTypeId();
                    s.Service_Type__c = 'Jubilación';
                    p.Clase_Servicio__c = 'Presentación';
                    p.SituacionPago__c = 'Cobrado';
                    t.Subject = 'Entregar informe jubilación presentación ' + e.Account.LastName;
                }
                when CONSULTORIA {
                    if (String.isBlank(o.Id)) {
                        o.Name = e.Account.CampmanyPremiumUser__pc == 'Active'
                            ? 'Premium CP ' + System.now().format('yyyy-MM-dd') + ' ' + e.Account.LastName
                            : 'CP ' + System.now().format('yyyy-MM-dd') + ' ' + e.Account.LastName;
                    }
                    p.Name = 'CP ' + e.Account.LastName + ' ' + System.now().format('yyyy-MM-dd');
                    exp.RecordTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName()
                        .get('Consultoria_Privada')
                        .getRecordTypeId();
                    exp.Picklist_Plantilla__c = 'CP01';
                    s.Service_Type__c = 'CP';
                    p.Clase_Servicio__c = 'CP';
                    p.SituacionPago__c = 'Cobrado';
                    t.Subject = 'Entregar informe CP ' + e.Account.LastName;
                }
                when COMPATIBILIDAD_TRABAJO {
                    if (String.isBlank(o.Id)) {
                        o.Name = e.Account.CampmanyPremiumUser__pc == 'Active'
                            ? 'Premium Compatibilidad ' + System.now().format('yyyy-MM-dd') + ' ' + e.Account.LastName
                            : 'Compatibilidad ' + System.now().format('yyyy-MM-dd') + ' ' + e.Account.LastName;
                    }
                    p.Name = 'Compa ' + e.Account.LastName + ' ' + System.now().format('yyyy-MM-dd');
                    exp.RecordTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName()
                        .get('Compatibilidad_trabajo')
                        .getRecordTypeId();
                    s.Service_Type__c = 'Compatibilidad IP - trabajo';
                    p.Clase_Servicio__c = 'Compatibilidad';
                    p.SituacionPago__c = 'Cobrado';
                    t.Subject = 'Entregar informe compatibilidad ' + e.Account.LastName;
                }
                when REVISION_OFICIO {
                    if (String.isBlank(o.Id)) {
                        o.Name = e.Account.CampmanyPremiumUser__pc == 'Active'
                            ? 'Premium Revisión Oficio ' + System.now().format('yyyy-MM-dd') + ' ' + e.Account.LastName
                            : 'Revisión Oficio ' + System.now().format('yyyy-MM-dd') + ' ' + e.Account.LastName;
                    }
                    p.Name = 'RO ' + e.Account.LastName + ' ' + System.now().format('yyyy-MM-dd');
                    exp.RecordTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName()
                        .get('Revision_oficio')
                        .getRecordTypeId();
                    s.Service_Type__c = 'Revisión grado oficio INSS';
                    p.Clase_Servicio__c = 'Revisión';
                    p.SituacionPago__c = 'Cobrado';
                    t.Subject = 'Entregar informe revisión oficio ' + e.Account.LastName;
                }
                when else {
                    continue;
                }
            }
            
            if (String.isBlank(o.Id)) {
                uow.registerNew(o);
            } else {
                uow.registerDirty(o);
            }
            
            OpportunityLineItem oli = setOpportunityProduct(getServiceType(e));
            
            if (String.isNotBlank(oli.PricebookEntryId)) {
                if (String.isBlank(o.Id)) {
                    uow.registerNew(oli, OpportunityLineItem.OpportunityId, o);
                }
            }
            
            uow.registerNew(s, Services__c.Oportunidad__c, o);
            uow.registerNew(exp, CaseRecord__c.Opportunity__c, o);
            uow.registerNew(p, RevisoPedido__c.Oportunidad__c, o);
            uow.registerRelationship(p, RevisoPedido__c.Expediente__c, exp);
            uow.registerNew(payment, Payment__c.Pedido__c, p);
            uow.registerRelationship(payment, Payment__c.Service__c, s);
            uow.registerDirty(e, Event.WhatId, o);
            uow.registerNew(t, Task.WhatId, exp);
        }
        
        MetadataTriggerHandler.bypass('Services.Pricing');
        uow.commitWork();
    }
    
    public static void linkOpportunities(List<Event> events, fflib_SObjectUnitOfWork uow) {
        Set<Id> contactIds = new Set<Id>();
        
        for (Event e : events) {
            if (String.isNotEmpty(e.WhoId)) {
                contactIds.add(e.WhoId);
            }
        }
        
        Map<Id, Account> accounts = new Map<Id, Account>();
        
        for (Account a : [
            SELECT
                Id,
                PersonContactId,
                LifecycleStageHubspot__pc,
                //LeadStatus__pc,
                (
                    SELECT Id
                    FROM Opportunities
                    WHERE StageName IN ('Prospecting', 'Analysing', 'Closed Won')
                    //AND LeadState__c = '[MQL] - Viable'
            ORDER BY CreatedDate DESC
            )
            FROM Account
            WHERE PersonContactId IN :contactIds
        ]) {
            accounts.put(a.PersonContactId, a);
        }
        
        for (Event e : events) {
            if (accounts.containsKey(e.WhoId) && !accounts.get(e.WhoId).Opportunities.isEmpty()) {
                e.WhatId = accounts.get(e.WhoId).Opportunities[0].Id;
                
                Account a = accounts.get(e.WhoId);
                
                if (String.isNotEmpty(a.LifecycleStageHubspot__pc) && a.LifecycleStageHubspot__pc != 'Customer') {
                    uow.registerDirty(
                        new Account(
                        Id = a.Id,
                    LifecycleStageHubspot__pc = 'salesqualifiedlead'
                        //LeadStatus__pc = '[SQL] - Citado/a'
                    )
                        );
                }
                
                uow.registerDirty(
                    new Opportunity(
                    Id = e.WhatId,
                OwnerId = e.OwnerId,
                Responsible__c = e.OwnerId,
                StageName = 'Negotiating'
                    )
                    );
            }
        }
    }
    
    public static ServiceType getServiceType(Event e) {
        if (String.isBlank(e.Subject) || e.Subject.startsWith('Canceled')) {
            return null;
        }
        
        if (
            e.Subject.contains('Estudio de jubilación PREM30') ||
            e.Subject.contains('Estudio de jubilación PREM40') ||
            e.Subject.contains('Estudio de jubilación E01') ||
            e.Subject.contains('Estudio de jubilación MAD') ||
            e.Subject.contains('Estudio de jubilación BCN')
        ) {
            return ServiceType.JUBILACION_ESTUDIO;
        }
        
        if (
            e.Subject.contains('Estudio y cálculo de jubilación EC02') ||
            e.Subject.contains('Estudio y cálculo de jubilación ECBCN') ||
            e.Subject.contains('Estudio y cálculo de jubilación ECMAD') ||
            e.Subject.contains('Estudio y cálculo de jubilación PREM30') ||
            e.Subject.contains('Estudio y cálculo de jubilación PREM40')
        ) {
            return ServiceType.JUBILACION_CALCULO;
        }
        
        if (
            e.Subject.contains('Estudio, cálculo y presentación de jubilación ECP03') ||
            e.Subject.contains('Estudio, cálculo y presentación de jubilación ECPMAD') ||
            e.Subject.contains('Estudio, cálculo y presentación de jubilación ECPBCN') ||
            e.Subject.contains('Estudio, cálculo y presentación de jubilación PREM30') ||
            e.Subject.contains('Estudio, cálculo y presentación de jubilación PREM40')
        ) {
            return ServiceType.JUBILACION_PRESENTACION;
        }
        
        if (e.Subject.containsIgnoreCase('Consultoría Privada')) {
            return ServiceType.CONSULTORIA;
        }
        
        if (e.Subject.contains('Compatibilidad incapacidad con trabajo')) {
            return ServiceType.COMPATIBILIDAD_TRABAJO;
        }
        
        if (e.Subject.contains('revisión de oficio')) {
            return ServiceType.REVISION_OFICIO;
        }
        
        return null;
    }
    
    public static Decimal getTarifa(Event e) {
        String metadataName = null;
        
        switch on getServiceType(e) {
            when JUBILACION_ESTUDIO {
                metadataName = 'EstudioJubilacion';
            }
            when JUBILACION_CALCULO {
                metadataName = 'EstudioYCalculo';
            }
            when JUBILACION_PRESENTACION {
                metadataName = 'EstudioCalculoYPresentacion';
            }
            when CONSULTORIA {
                metadataName = 'ConsultoriaPrivada';
            }
            when COMPATIBILIDAD_TRABAJO {
                metadataName = 'CompatibilidadTrabajo';
            }
            when REVISION_OFICIO {
                metadataName = 'RevisionOficio';
            }
        }
        
        if (metadataName == null) {
            return null;
        }
        
        switch on e.Account.Plan_de_Premium__c {
            when 'Plus 6 meses', 'Plus 12 meses', 'Plus prepago', 'Plus mensual' {
                return tarifas.get(metadataName).PrecioTarifaSinIva__c *
                    (1 - tarifas.get(metadataName).DescuentoPremiumPlus__c / 100);
            }
            when 'Total 6 meses', 'Total 12 meses', 'Total prepago', 'Total mensual' {
                return tarifas.get(metadataName).PrecioTarifaSinIva__c *
                    (1 - tarifas.get(metadataName).DescuentoPremiumTotal__c / 100);
            }
            when 'Pensionista prepago', 'Pensionista mensual' {
                return tarifas.get(metadataName).PrecioTarifaSinIva__c *
                    (1 - tarifas.get(metadataName).DescuentoPremiumPensionista__c / 100);
            }
            when else {
                return tarifas.get(metadataName).PrecioTarifaSinIva__c;
            }
        }
    }
    
    public static void setHighVelocitySalesFieldOnParentAccount(List<Event> events) {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(new List<Schema.SObjectType>{ Account.SObjectType });
        
        for (Event e : events) {
            if (String.isEmpty(e.AccountId)) {
                continue;
            }
            
            if (e.Subject.containsIgnoreCase('Consultoría Privada')) {
                uow.registerDirty(new Account(Id = e.AccountId, HVS_automate__pc = 'CalendlyCP'));
            }
            
            if (e.Subject.containsIgnoreCase('Revisión Oficio')) {
                uow.registerDirty(new Account(Id = e.AccountId, HVS_automate__pc = 'CalendlyRO'));
            }
            
            if (e.Subject.containsIgnoreCase('Compatibilidad')) {
                uow.registerDirty(new Account(Id = e.AccountId, HVS_automate__pc = 'CalendlyCompatibilidad'));
            }
            
            if (e.Subject.containsIgnoreCase('Jubilación')) {
                uow.registerDirty(new Account(Id = e.AccountId, HVS_automate__pc = 'CalendlyJubilacion'));
            }
            
            if (
                e.Subject.contains('Visita con abogado') ||
                e.Subject.contains('PREB') ||
                e.Subject.contains('PREM') ||
                e.Subject.contains('TELB') ||
                e.Subject.contains('TELM') ||
                e.Subject.contains('TELR') ||
                e.Subject.contains('PHOB') ||
                e.Subject.contains('PHOM') ||
                e.Subject.contains('PHOR')
            ) {
                uow.registerDirty(new Account(Id = e.AccountId, HVS_automate__pc = 'VisitaAbogado'));
            }
            
            uow.commitWork();
        }
    }
    
    public static Opportunity setOpportunityFields(Event e, List<Opportunity> opportunities, Opportunity o) {
        if (opportunities.isEmpty()) {
            o.AccountId = e.AccountId;
            o.CloseDate = System.today();
            o.OwnerId = API_USER.isEmpty() ? e.OwnerId : API_USER[0].Id;
            o.Responsible__c = e.OwnerId;
            o.RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName()
                .get('Direct')
                .getRecordTypeId();
            
            return o;
        }
        
        for (Opportunity opp : opportunities) {
            for (OpportunityLineItem oli : opp.OpportunityLineItems) {
                switch on getServiceType(e) {
                    when JUBILACION_ESTUDIO {
                        if (oli.Product2.Name == 'Jubilación - Estudio') {
                            o.Id = opp.Id;
                            return o;
                        }
                    }
                    when JUBILACION_CALCULO {
                        if (oli.Product2.Name == 'Jubilación - Cálculo') {
                            o.Id = opp.Id;
                            return o;
                        }
                    }
                    when JUBILACION_PRESENTACION {
                        if (oli.Product2.Name == 'Jubilación - Presentación') {
                            o.Id = opp.Id;
                            return o;
                        }
                    }
                    when CONSULTORIA {
                        if (new List<String>{ 'CP', 'CP Jorge' }.contains(oli.Product2.Name)) {
                            o.Id = opp.Id;
                            return o;
                        }
                    }
                    when COMPATIBILIDAD_TRABAJO {
                        if (oli.Product2.Name == 'Compatibilidad trabajo') {
                            o.Id = opp.Id;
                            return o;
                        }
                    }
                    when REVISION_OFICIO {
                        if (oli.Product2.Name == 'Revisión de oficio') {
                            o.Id = opp.Id;
                            return o;
                        }
                    }
                }
            }
        }
        
        o.AccountId = e.AccountId;
        o.CloseDate = System.today();
        o.OwnerId = API_USER.isEmpty() ? e.OwnerId : API_USER[0].Id;
        o.Responsible__c = e.OwnerId;
        o.RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName()
            .get('Valoracion')
            .getRecordTypeId();
        
        return o;
    }
    
    public static OpportunityLineItem setOpportunityProduct(ServiceType type) {
        Map<String, PricebookEntry> priceByProductName = new Map<String, PricebookEntry>();
        
        for (PricebookEntry pe : [
            SELECT Id, UnitPrice, Product2.Name
            FROM PricebookEntry
            WHERE Pricebook2.IsStandard = TRUE
        ]) {
            if (String.isNotBlank(pe.Product2.Name)) {
                priceByProductName.put(pe.Product2.Name, pe);
            }
        }
        
        OpportunityLineItem oli = new OpportunityLineItem(Quantity = 1);
        
        switch on type {
            when JUBILACION_ESTUDIO {
                if (priceByProductName.containsKey('Jubilación - Estudio')) {
                    oli.PricebookEntryId = priceByProductName.get('Jubilación - Estudio').Id;
                    oli.UnitPrice = priceByProductName.get('Jubilación - Estudio').UnitPrice;
                }
            }
            when JUBILACION_CALCULO {
                if (priceByProductName.containsKey('Jubilación - Cálculo')) {
                    oli.PricebookEntryId = priceByProductName.get('Jubilación - Cálculo').Id;
                    oli.UnitPrice = priceByProductName.get('Jubilación - Cálculo').UnitPrice;
                }
            }
            when JUBILACION_PRESENTACION {
                if (priceByProductName.containsKey('Jubilación - Presentación')) {
                    oli.PricebookEntryId = priceByProductName.get('Jubilación - Presentación').Id;
                    oli.UnitPrice = priceByProductName.get('Jubilación - Presentación').UnitPrice;
                }
            }
            when CONSULTORIA {
                if (priceByProductName.containsKey('CP')) {
                    oli.PricebookEntryId = priceByProductName.get('CP').Id;
                    oli.UnitPrice = priceByProductName.get('CP').UnitPrice;
                }
            }
            when COMPATIBILIDAD_TRABAJO {
                if (priceByProductName.containsKey('Compatibilidad trabajo')) {
                    oli.PricebookEntryId = priceByProductName.get('Compatibilidad trabajo').Id;
                    oli.UnitPrice = priceByProductName.get('Compatibilidad trabajo').UnitPrice;
                }
            }
            when REVISION_OFICIO {
                if (priceByProductName.containsKey('Revisión de oficio')) {
                    oli.PricebookEntryId = priceByProductName.get('Revisión de oficio').Id;
                    oli.UnitPrice = priceByProductName.get('Revisión de oficio').UnitPrice;
                }
            }
        }
        
        return oli;
    }
}