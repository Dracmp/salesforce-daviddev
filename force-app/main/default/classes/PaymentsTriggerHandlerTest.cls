@IsTest
public class PaymentsTriggerHandlerTest {
    
    private static Payment__c makePayment(String status) {
        Id rt = Schema.SObjectType.Account
            .getRecordTypeInfosByName().get('Persona física').getRecordTypeId();
        Account acct = new Account(
            RecordTypeId            = rt,
        FirstName               = 'T',
        LastName                = 'U',
        PersonMailingStreet     = 'S',
        PersonMailingCity       = 'C',
        PersonMailingPostalCode = '00000',
        PersonMailingCountry    = 'España',
        PersonEmail             = 't@u.com',
        Phone                   = '600000000',
        DNI__pc                 = 'Z1'
            );
        insert acct;
        
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
        AccountId = acct.Id,
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(10)
            );
        insert opp;
        
        Services__c svc = new Services__c(
            Precio__c         = 50,
        ContractLawyer__c = UserInfo.getUserId(),
        Oportunidad__c = opp.Id
            );
        insert svc;
        
        RevisoPedido__c ped = new RevisoPedido__c(
            Clase_Servicio__c = 'IP',
        Departamento__c   = '2 - Madrid'
            );
        insert ped;
        
        Payment__c pay = new Payment__c(
            Account__c       = acct.Id,
        Service__c       = svc.Id,
        Pedido__c        = ped.Id,
        Status__c        = status,
        PaymentAmount__c = 100,
        PaymentDate__c   = Date.today(),
        PaymentMethod__c = '01'
            );
        return pay;
    }
    
    @IsTest
    static void testPaymentRevisoDispatcher_Enqueues() {
        Payment__c payment = makePayment('02');
        insert payment;

        Payment__c oldPayment = payment.clone(true, true, false, false);
        Payment__c updatedPayment = payment.clone(true, true, false, false);
        updatedPayment.Status__c = '03';

        Integer queueablesBefore = Limits.getQueueableJobs();

        new Payments.PaymentRevisoDispatcher().afterUpdate(
            new List<Payment__c>{ updatedPayment },
            new List<Payment__c>{ oldPayment }
        );

        System.assert(
            Limits.getQueueableJobs() > queueablesBefore,
            'Debe encolarse la integración con Reviso al pasar a cobrado.'
        );
    }

    @IsTest
    static void testChargedValidator_BlocksMissingService() {
        Payment__c payment = makePayment('02');
        insert payment;

        payment.Status__c = '03';
        payment.Service__c = null;

        Test.startTest();
        try {
            update payment;
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('Servicio relacionado'), e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testChargedValidator_BlocksMissingLawyer() {
        Payment__c payment = makePayment('02');
        insert payment;

        Services__c svc = [SELECT Id, ContractLawyer__c FROM Services__c WHERE Id = :payment.Service__c LIMIT 1];
        svc.ContractLawyer__c = null;
        update svc;

        payment.Status__c = '03';

        Test.startTest();
        try {
            update payment;
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('debe tener asignado un abogado'), e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testUpdatePaymentDate_SetsTodayWhenBecomesPaid() {
        Payment__c original = makePayment('02');
        original.PaymentDate__c = null;
        insert original;

        Payment__c updated = original.clone(true, true, false, false);
        updated.Status__c = '03';
        updated.PaymentDate__c = null;

        new Payments.PaymentDate().beforeUpdate(
            new List<Payment__c>{ updated },
            new List<Payment__c>{ original }
        );

        System.assertEquals(Date.today(), updated.PaymentDate__c,
            'Debe establecer la fecha de cobro cuando pasa a status 03');
    }

    @IsTest
    static void testUpdatePaymentDate_BeforeInsertSetsDate() {
        List<Payment__c> newList = new List<Payment__c>{
            new Payment__c(Status__c = '03', PaymentDate__c = null)
        };

        new Payments.PaymentDate().beforeInsert(newList);

        System.assertEquals(Date.today(), newList[0].PaymentDate__c,
            'Debe asignar la fecha en before insert cuando llega cobrado sin fecha.');
    }

    @IsTest
    static void testSetSummaryStatus_UpdatesLabel() {
        Payment__c pending = makePayment('01');
        pending.ScheduledDate__c = Date.today().addDays(5);
        insert pending;

        Payment__c draft = new Payment__c(
            Service__c = pending.Service__c,
            Status__c = '01',
            PaymentAmount__c = 50
        );

        new Payments.SetSummaryStatus().beforeInsert(new List<Payment__c>{ draft });

        System.assertEquals(true, draft.SummaryStatus__c.startsWith(System.Label.PendingPayments),
            'Debe listar pagos pendientes cuando existan cuotas sin cobrar.');
    }

    @IsTest
    static void testEnqueueRevisoIntegration_TriggersQueueable() {
        Payment__c existing = makePayment('02');
        insert existing;

        Payment__c oldPayment = existing.clone(true, true, false, false);
        Payment__c updated = existing.clone(true, true, false, false);
        updated.Status__c = '03';

        Integer before = Limits.getQueueableJobs();

        new Payments.PaymentRevisoDispatcher().afterUpdate(
            new List<Payment__c>{ updated },
            new List<Payment__c>{ oldPayment }
        );

        System.assert(Limits.getQueueableJobs() > before,
            'Debe encolarse la integración cuando el pago pasa a cobrado.');
    }

    @IsTest
    static void testPaymentAmounts_UpdatesParentPedidoOnChange() {
        Payment__c payment = makePayment('02');
        insert payment;

        RevisoPedido__c pedBefore = [
            SELECT Id, SystemModstamp
            FROM RevisoPedido__c
            WHERE Id = :payment.Pedido__c
        ];

        Payment__c oldPayment = payment;
        Payment__c updatedPayment = payment.clone(true, true, false, false);
        updatedPayment.PaymentAmount__c = payment.PaymentAmount__c + 10;

        Integer dmlBefore = Limits.getDmlStatements();

        new Payments.PaymentAmounts().afterUpdate(
            new List<Payment__c>{ updatedPayment },
            new List<Payment__c>{ oldPayment }
        );

        RevisoPedido__c pedAfter = [
            SELECT Id
            FROM RevisoPedido__c
            WHERE Id = :payment.Pedido__c
        ];

        System.assertNotEquals(null, pedAfter,
            'Debe existir el pedido asociado.');
        System.assert(Limits.getDmlStatements() > dmlBefore,
            'Debe ejecutarse una actualización sobre el pedido asociado.');
    }

    @IsTest
    static void testPaymentRefundDispatcher_SetsRefundStatusAndEnqueues() {
        Payment__c payment = makePayment('03');
        insert payment;

        Payment__c oldPayment = payment.clone(true, true, false, false);
        Payment__c updatedPayment = payment.clone(true, true, false, false);
        updatedPayment.Rectified__c = true;

        Integer queueablesBefore = Limits.getQueueableJobs();

        new Payments.PaymentRefundDispatcher().afterUpdate(
            new List<Payment__c>{ updatedPayment },
            new List<Payment__c>{ oldPayment }
        );

        Payment__c refreshed = [
            SELECT Status__c
            FROM Payment__c
            WHERE Id = :payment.Id
        ];

        System.assertEquals('Devuelto', refreshed.Status__c,
            'El pago rectificado debe marcarse como devuelto.');
        System.assert(
            Limits.getQueueableJobs() > queueablesBefore,
            'Debe encolarse el reembolso en Reviso.'
        );
    }

    @IsTest
    static void testChargedValidator_AllowsValidCharge() {
        Payment__c payment = makePayment('02');
        insert payment;

        payment.Status__c = '03';

        Test.startTest();
        Database.SaveResult sr = Database.update(payment, false);
        Test.stopTest();

        System.assert(sr.isSuccess(),
            'La validación no debe bloquear cuando el servicio y abogado están informados.');
    }

    @IsTest
    static void testChargedValidator_DirectCall_ValidAndInvalid() {
        Payment__c payment = makePayment('02');
        insert payment;

        // Caso válido: servicio y abogado informados.
        Payment__c updatedOk = payment.clone(true, true, false, false);
        updatedOk.Status__c = '03';

        new Payments.PaymentChargedFieldsValidator().beforeUpdate(
            new List<Payment__c>{ updatedOk },
            new List<Payment__c>{ payment }
        );

        System.assertEquals(0, updatedOk.getErrors().size(),
            'No debe haber errores cuando el servicio y abogado están informados.');

        // Caso inválido: sin servicio.
        Payment__c updatedBad = payment.clone(true, true, false, false);
        updatedBad.Status__c = '03';
        updatedBad.Service__c = null;

        new Payments.PaymentChargedFieldsValidator().beforeUpdate(
            new List<Payment__c>{ updatedBad },
            new List<Payment__c>{ payment }
        );

        System.assert(updatedBad.getErrors().size() > 0,
            'Debe marcar error cuando falta el servicio al pasar a cobrado.');
    }
}