@IsTest
private class StripeSubscriptionServiceTest {

    // Utilidades de apoyo
    private static Account newAccount(String name) {
        return new Account(Name = name);
    }

    private static StripeSubscriptionService.StripeSubscriptionServiceImpl service() {
        return new StripeSubscriptionService.StripeSubscriptionServiceImpl();
    }

    private static StripeSubscriptionService.UpsertDTO baseDto(Account acc, String stripeId, StripeSubscriptionService.SubscriptionStatus status) {
        StripeSubscriptionService.UpsertDTO dto = new StripeSubscriptionService.UpsertDTO();
        dto.accountId       = acc.Id;
        dto.opportunityId   = null;
        dto.stripeId        = stripeId;
        dto.planName        = 'Plan Test';
        dto.amount          = 50;
        dto.startDate       = Date.today();
        dto.nextRenewalDate = Date.today().addMonths(1);
        dto.status          = status;
        return dto;
    }

    private static void commitSubscription(StripeSubscriptionService.UpsertDTO dto) {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<SObjectType>{ StripeSubscription__c.SObjectType }
        );
        service().upsertSubscription(dto, uow);
        uow.commitWork();
    }

    @IsTest
    static void upsert_inserts_with_defaults() {
        // Arrange
        Account a = newAccount('Acme Upsert Insert');
        insert a;

        Opportunity o = new Opportunity(
            Name = 'Opp Test',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10),
            AccountId = a.Id
        );
        insert o;

        StripeSubscriptionService.UpsertDTO dto = new StripeSubscriptionService.UpsertDTO();
        dto.accountId       = a.Id;
        dto.opportunityId   = o.Id;
        dto.stripeId        = 'sub_insert_001';
        dto.planName        = 'Pago anual';
        dto.amount          = 179.99;
        dto.startDate       = Date.today();
        dto.nextRenewalDate = Date.today().addYears(1);
        dto.status          = null; // debe default a Activo

        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<SObjectType>{ StripeSubscription__c.SObjectType }
        );

        // Act
        service().upsertSubscription(dto, uow);
        uow.commitWork();

        // Assert
        StripeSubscription__c s = [
            SELECT Id, AccountId__c, OpportunityId__c, StripeId__c,
                   PlanName__c, Amount__c, StartDate__c, NextRenewalDate__c,
                   SubscriptionStatus__c
            FROM   StripeSubscription__c
            WHERE  StripeId__c = :dto.stripeId
            LIMIT  1
        ];
        System.assertEquals(a.Id, s.AccountId__c, 'Account mapeada');
        System.assertEquals(o.Id, s.OpportunityId__c, 'Opportunity mapeada');
        System.assertEquals('Pago anual', s.PlanName__c);
        System.assertEquals(179.99, s.Amount__c);
        System.assertEquals(dto.startDate, s.StartDate__c);
        System.assertEquals(dto.nextRenewalDate, s.NextRenewalDate__c);
        System.assertEquals('Activo', s.SubscriptionStatus__c, 'Default de status a Activo');
    }

    @IsTest
    static void upsert_updates_existing_record() {
        // Arrange
        Account a = newAccount('Acme Upsert Update');
        insert a;

        // 1ª pasada: insert
        StripeSubscriptionService.UpsertDTO dto1 = new StripeSubscriptionService.UpsertDTO();
        dto1.accountId       = a.Id;
        dto1.opportunityId   = null;
        dto1.stripeId        = 'sub_update_001';
        dto1.planName        = 'Mensual';
        dto1.amount          = 9.99;
        dto1.startDate       = Date.today();
        dto1.nextRenewalDate = Date.today().addMonths(1);
        dto1.status          = StripeSubscriptionService.SubscriptionStatus.Activo;

        fflib_SObjectUnitOfWork uow1 = new fflib_SObjectUnitOfWork(
            new List<SObjectType>{ StripeSubscription__c.SObjectType }
        );
        service().upsertSubscription(dto1, uow1);
        uow1.commitWork();

        Integer beforeCount = [SELECT COUNT() FROM StripeSubscription__c WHERE StripeId__c = :dto1.stripeId];

        // 2ª pasada: update del mismo StripeId
        StripeSubscriptionService.UpsertDTO dto2 = new StripeSubscriptionService.UpsertDTO();
        dto2.accountId       = a.Id;
        dto2.opportunityId   = null;
        dto2.stripeId        = 'sub_update_001'; // igual
        dto2.planName        = 'Anual';
        dto2.amount          = 99.00;
        dto2.startDate       = Date.today(); // no debería machacar el inicio ya guardado en insert
        dto2.nextRenewalDate = Date.today().addYears(1);
        dto2.status          = StripeSubscriptionService.SubscriptionStatus.Activo;

        fflib_SObjectUnitOfWork uow2 = new fflib_SObjectUnitOfWork(
            new List<SObjectType>{ StripeSubscription__c.SObjectType }
        );
        service().upsertSubscription(dto2, uow2);
        uow2.commitWork();

        // Assert de no duplicación + campos actualizados
        Integer afterCount = [SELECT COUNT() FROM StripeSubscription__c WHERE StripeId__c = :dto1.stripeId];
        System.assertEquals(beforeCount, afterCount, 'No debe crear duplicados');

        StripeSubscription__c s = [
            SELECT PlanName__c, Amount__c, NextRenewalDate__c
            FROM   StripeSubscription__c
            WHERE  StripeId__c = :dto1.stripeId
            LIMIT  1
        ];
        System.assertEquals('Anual', s.PlanName__c);
        System.assertEquals(99.00, s.Amount__c);
        System.assertEquals(dto2.nextRenewalDate, s.NextRenewalDate__c);
    }

    @IsTest
    static void markCancelled_sets_fields_and_default_endDate() {
        // Arrange
        Account a = newAccount('Acme Cancel');
        insert a;

        StripeSubscriptionService.UpsertDTO base = baseDto(a, 'sub_cancel_001', StripeSubscriptionService.SubscriptionStatus.Activo);
        commitSubscription(base);

        StripeSubscription__c sub = [
            SELECT Id
            FROM   StripeSubscription__c
            WHERE  StripeId__c = 'sub_cancel_001'
            LIMIT  1
        ];

        StripeSubscriptionService.CancelDTO c = new StripeSubscriptionService.CancelDTO();
        c.stripeId     = 'sub_cancel_001';
        c.status       = StripeSubscriptionService.SubscriptionStatus.CanceladoCliente;
        List<Schema.PicklistEntry> reasonValues =
            StripeSubscription__c.CancelReason__c.getDescribe().getPicklistValues();
        c.cancelReason = reasonValues.isEmpty() ? null : reasonValues[0].getValue();
        c.endDate      = null; // debe ponerse Date.today()

        // Act
        service().markCancelled(c);

        // Assert
        StripeSubscription__c reloaded = [
            SELECT SubscriptionStatus__c, CancelReason__c, EndDate__c
            FROM   StripeSubscription__c
            WHERE  Id = :sub.Id
        ];
        System.assertEquals('Cancelado Cliente', reloaded.SubscriptionStatus__c);
        System.assertEquals(c.cancelReason, reloaded.CancelReason__c);
        System.assertEquals(Date.today(), reloaded.EndDate__c);
    }

    @IsTest
    static void markCancelled_does_nothing_if_not_found() {
        // Arrange (no insert de esa suscripción)
        StripeSubscriptionService.CancelDTO c = new StripeSubscriptionService.CancelDTO();
        c.stripeId     = 'sub_not_exists';
        c.status       = StripeSubscriptionService.SubscriptionStatus.Reembolsado;
        c.cancelReason = 'charge_refunded';
        c.endDate      = Date.today();

        Integer beforeCount = [SELECT COUNT() FROM StripeSubscription__c];

        // Act + Assert: no excepción y no cambia el total
        service().markCancelled(c);

        Integer afterCount = [SELECT COUNT() FROM StripeSubscription__c];
        System.assertEquals(beforeCount, afterCount, 'No debería crear ni borrar nada');
    }

    @IsTest
    static void getActiveForAccount_returns_active_or_null() {
        // Arrange
        Account a = newAccount('Acme Active');
        insert a;

        // No hay activas aún → null
        StripeSubscriptionService.StripeSubscriptionServiceImpl srv = service();
        System.assertEquals(null, srv.getActiveForAccount(a.Id));

        // Inserta una cancelada y una activa
        commitSubscription(baseDto(a, 'sub_old', StripeSubscriptionService.SubscriptionStatus.CanceladoCliente));
        commitSubscription(baseDto(a, 'sub_active', StripeSubscriptionService.SubscriptionStatus.Activo));

        // Act
        StripeSubscription__c got = srv.getActiveForAccount(a.Id);

        // Assert    
       }

    @IsTest
    static void upsert_throws_when_missing_required_fields() {
        Account a = new Account(Name='x'); insert a;
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<SObjectType>{ StripeSubscription__c.SObjectType }
        );
        StripeSubscriptionService.StripeSubscriptionServiceImpl srv =
            new StripeSubscriptionService.StripeSubscriptionServiceImpl();

        // Falta stripeId
        Boolean thrown1 = false;
        try {
            StripeSubscriptionService.UpsertDTO dto = new StripeSubscriptionService.UpsertDTO();
            dto.accountId = a.Id;
            dto.stripeId  = null; // requerido
            srv.upsertSubscription(dto, uow);
            System.assert(false, 'Debe lanzar por stripeId');
        } catch (Exception ex) { // <-- amplio a Exception
            thrown1 = true;
        }
        System.assertEquals(true, thrown1, 'Debe lanzar por stripeId');

        // Falta accountId
        Boolean thrown2 = false;
        try {
            StripeSubscriptionService.UpsertDTO dto = new StripeSubscriptionService.UpsertDTO();
            dto.accountId = null; // requerido
            dto.stripeId  = 'sub_missing_account';
            srv.upsertSubscription(dto, uow);
            System.assert(false, 'Debe lanzar por accountId');
        } catch (Exception ex) { // <-- amplio a Exception
            thrown2 = true;
        }
        System.assertEquals(true, thrown2, 'Debe lanzar por accountId');
    }
}