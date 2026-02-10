@IsTest
private class RevisoPedidoServiceTest {

    private static Account newPersonAccount(String lastName, String province) {
        return new Account(
            FirstName    = 'Test',
            LastName     = lastName,
            Province__pc = province,
            RecordTypeId = Schema.SObjectType.Account
                               .getRecordTypeInfosByDeveloperName()
                               .get('PersonAccount')
                               .getRecordTypeId()
        );
    }

    @TestSetup
    static void setup() {
        insert newPersonAccount('Buyer',  'Madrid');
        insert newPersonAccount('Second', 'Barcelona');
    }

    @IsTest
    static void test_newPedido_no_dml() {
        Account a = [SELECT Id, PersonContactId, Province__pc FROM Account WHERE LastName = 'Buyer' LIMIT 1];

        RevisoPedidoService.CreationRevisoDTO dto = new RevisoPedidoService.CreationRevisoDTO();
        dto.accountId       = a.Id;
        dto.personAccountId = a.PersonContactId;  
        dto.precio          = 150.00;
        dto.provincia       = 'Madrid';
        dto.asesorId        = UserInfo.getUserId();
        dto.abogadoId       = UserInfo.getUserId();
        dto.ownerId         = UserInfo.getUserId();
        dto.claseServicio   = 'Estudio';
        dto.type            = 'Online';
        dto.situacionPago   = null;               
        dto.fechaPedido     = null;               
        dto.nombre          = 'Pedido prueba';
        dto.stripeChargeId  = 'ch_test_123';

        RevisoPedidoService.RevisoPedidoServiceInterface srv =
            new RevisoPedidoService.RevisoPedidoServiceImpl();

        RevisoPedido__c p = srv.newPedido(dto);

        System.assertEquals(a.PersonContactId, p.PersonAccount__c);
        System.assertEquals(150.00, p.Precio__c);
        System.assertEquals('Estudio', p.Clase_Servicio__c);
        System.assertEquals('Online',  p.Type__c);
        System.assertEquals('ch_test_123', p.StripeChargeId__c);
        System.assertEquals(UserInfo.getUserId(), p.OwnerId);
        System.assertEquals(UserInfo.getUserId(), p.Asesor__c);
        System.assertEquals(UserInfo.getUserId(), p.Abogado__c);
        System.assertEquals('Pendiente', p.SituacionPago__c);
        System.assertEquals(Date.today(), p.Fecha_pedido__c);
    }

    @IsTest
    static void test_newPedidos_multiple() {
        Account a = [SELECT Id, PersonContactId FROM Account WHERE LastName = 'Second' LIMIT 1];

        RevisoPedidoService.CreationRevisoDTO d1 = new RevisoPedidoService.CreationRevisoDTO();
        d1.accountId       = a.Id;
        d1.personAccountId = a.PersonContactId;
        d1.precio          = 10;
        d1.provincia       = 'Barcelona';
        d1.ownerId         = UserInfo.getUserId();

        RevisoPedidoService.CreationRevisoDTO d2 = new RevisoPedidoService.CreationRevisoDTO();
        d2.accountId       = a.Id;
        d2.personAccountId = a.PersonContactId;
        d2.precio          = 20;
        d2.provincia       = 'Barcelona';
        d2.ownerId         = null;                     
        d2.asesorId        = UserInfo.getUserId();

        RevisoPedidoService.RevisoPedidoServiceInterface srv =
            new RevisoPedidoService.RevisoPedidoServiceImpl();

        List<RevisoPedido__c> pedidos = srv.newPedidos(new List<RevisoPedidoService.CreationRevisoDTO>{ d1, d2 });

        System.assertEquals(2, pedidos.size());
        System.assertEquals(UserInfo.getUserId(), pedidos[0].OwnerId, 'Owner explícito');
        System.assertEquals(UserInfo.getUserId(), pedidos[1].OwnerId, 'Fallback a asesorId');
    }

    @IsTest
    static void test_validate_required_fields_missing() {
        RevisoPedidoService.RevisoPedidoServiceInterface srv =
            new RevisoPedidoService.RevisoPedidoServiceImpl();

        RevisoPedidoService.CreationRevisoDTO bad1 = new RevisoPedidoService.CreationRevisoDTO();
        bad1.accountId = null;
        bad1.precio    = 1;
        try {
            srv.newPedido(bad1);
            System.assert(false, 'Debe lanzar cuando falta accountId');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('accountId'));
        }

        Account a = [SELECT Id, PersonContactId FROM Account LIMIT 1];
        RevisoPedidoService.CreationRevisoDTO bad2 = new RevisoPedidoService.CreationRevisoDTO();
        bad2.accountId       = a.Id;
        bad2.personAccountId = a.PersonContactId;
        bad2.precio          = null;
        try {
            srv.newPedido(bad2);
            System.assert(false, 'Debe lanzar cuando falta precio');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('precio'));
        }
    }

    @IsTest
    static void test_createAndCommit_contract_resilient_to_org_rules() {
        Account a = [SELECT Id, PersonContactId FROM Account WHERE LastName = 'Buyer' LIMIT 1];

        RevisoPedidoService.CreationRevisoDTO dto = new RevisoPedidoService.CreationRevisoDTO();
        dto.accountId       = a.Id;
        dto.personAccountId = a.PersonContactId;   
        dto.precio          = 99.99;
        dto.provincia       = 'Madrid';
        dto.claseServicio   = 'Cálculo';
        dto.nombre          = 'Pedido DML';

        RevisoPedidoService.RevisoPedidoServiceInterface srv =
            new RevisoPedidoService.RevisoPedidoServiceImpl();

        Test.startTest();
        Map<String,Object> res = srv.createAndCommit(dto);
        Test.stopTest();

        System.assertNotEquals(null, res, 'Debe devolver un Map');

    }

    @IsTest
    static void test_departamento_provided_skips_lookup() {
        Account a = [SELECT Id, PersonContactId FROM Account WHERE LastName = 'Buyer' LIMIT 1];

        RevisoPedidoService.CreationRevisoDTO dto = new RevisoPedidoService.CreationRevisoDTO();
        dto.accountId       = a.Id;
        dto.personAccountId = a.PersonContactId;
        dto.precio          = 55;
        dto.departamento    = 'Dept Provided';
        dto.provincia       = '08';
        dto.asesorId        = UserInfo.getUserId();

        RevisoPedido__c p = new RevisoPedidoService.RevisoPedidoServiceImpl().newPedido(dto);

        System.assertEquals('Dept Provided', p.Departamento__c);
    }

}