@IsTest
private class PedidoServiceTest {

    @TestSetup
    static void setup() {
        Account pa = new Account(
            FirstName    = 'Test',
            LastName     = 'Dept',
            Province__pc = '28', // Madrid
            RecordTypeId = Schema.SObjectType.Account
                .getRecordTypeInfosByDeveloperName()
                .get('PersonAccount')
                .getRecordTypeId()
        );
        insert pa;
    }

    @IsTest
    static void testSetDepartment_setsWhenBlank() {
        Account pa = [SELECT PersonContactId, Province__pc FROM Account WHERE LastName = 'Dept' LIMIT 1];

        RevisoPedido__c pedido = new RevisoPedido__c(
            PersonAccount__c = pa.PersonContactId,
            Departamento__c  = null
        );

        PedidoService.setDepartment(new List<RevisoPedido__c>{ pedido });

        System.assertEquals('2 - Madrid', pedido.Departamento__c, 'Debe asignar Madrid según la provincia del account');
    }

    @IsTest
    static void testSetDepartment_keepsExistingValue() {
        Account pa = [SELECT PersonContactId FROM Account WHERE LastName = 'Dept' LIMIT 1];

        RevisoPedido__c pedido = new RevisoPedido__c(
            PersonAccount__c = pa.PersonContactId,
            Departamento__c  = '3 - Resto de España'
        );

        PedidoService.setDepartment(new List<RevisoPedido__c>{ pedido });

        System.assertEquals('3 - Resto de España', pedido.Departamento__c, 'No debe sobreescribir un departamento ya informado');
    }

    @IsTest
    static void testSetPaymentAmounts_calculatesPendingAndPaid() {
        Account pa = [SELECT PersonContactId FROM Account WHERE LastName = 'Dept' LIMIT 1];

        RevisoPedido__c ped = new RevisoPedido__c(
            PersonAccount__c = pa.PersonContactId,
            Departamento__c  = '2 - Madrid'
        );
        insert ped;

        insert new Payment__c(
            Pedido__c        = ped.Id,
            PaymentAmount__c = 100,
            Status__c        = '02' // pendiente
        );
        insert new Payment__c(
            Pedido__c        = ped.Id,
            PaymentAmount__c = 50,
            Status__c        = '03' // cobrado
        );

        RevisoPedido__c toCalc = [
            SELECT Id, PaidAmount__c, PendingAmount__c, SituacionPago__c
            FROM RevisoPedido__c
            WHERE Id = :ped.Id
        ];

        PedidoService.setPaymentAmounts(new List<RevisoPedido__c>{ toCalc });

        System.assertEquals(50, toCalc.PaidAmount__c, 'Debe sumar importes cobrados');
        System.assertEquals(100, toCalc.PendingAmount__c, 'Debe sumar importes pendientes');
        System.assertEquals('Fraccionado', toCalc.SituacionPago__c, 'Debe marcar fraccionado cuando hay pendiente y cobrado');
    }
}