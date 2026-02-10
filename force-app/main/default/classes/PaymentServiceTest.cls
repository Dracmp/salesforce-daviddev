@IsTest
public class PaymentServiceTest {
    
    private static Id rtId(String sObjName, String devName) {
        List<RecordType> rts = [
            SELECT Id
              FROM RecordType
             WHERE SobjectType = :sObjName
               AND DeveloperName = :devName
             LIMIT 1
        ];
        return rts.isEmpty() ? null : rts[0].Id;
    }
    
    @TestSetup
    static void setup() {
        insert new Counter_del2__c(
            JUB__c = 1, SS__c = 1, LA__c = 1,
        CI__c  = 1, CO__c = 1, CP__c = 1, RO__c = 1
            );
        
        Account acc = new Account(
            FirstName       = 'Peter',
        LastName        = 'Parker',
        PersonEmail     = 'test@class.com',
        PersonBirthdate = Date.today().addYears(-30),
        RecordTypeId    = rtId('Account', 'PersonAccount')
            );
        insert acc;
        
        Opportunity opp = new Opportunity(
            Name           = 'Test Opp',
        StageName      = 'Analysing',
        CloseDate      = Date.today(),
        BuyerPersona__c= '01',
        Responsible__c = UserInfo.getUserId(),
        RecordTypeId   = rtId('Opportunity', 'Valoracion')
            );
        insert opp;
        
        Services__c svc = new Services__c(
            Name        = 'Servicio Demo',
        Account__c  = acc.Id,
        Oportunidad__c = opp.Id,
        Precio__c   = 2000,
        Payments__c = 3
            );
        insert svc;
        
        insert new Payment__c(
            Service__c        = svc.Id,
        Account__c        = acc.Id,
        Status__c         = '03',
        PaymentDate__c    = Date.today(),
        PaymentMethod__c  = '01',
        ScheduledDate__c  = Date.today().addDays(-5)
            );
    }
    
    private static PaymentService.PaymentServiceInterface newService() {
        return new PaymentService.PaymentServiceImpl();
    }

    private static Services__c serviceWithAccount() {
        List<Services__c> services = [
            SELECT Id, Account__c
              FROM Services__c
             WHERE Account__c != null
             LIMIT 1
        ];

        if (!services.isEmpty()) {
            return services[0];
        }

        Account acc = buildAccount();
        Opportunity opp = new Opportunity(
            Name      = 'Opp Auto',
            StageName = 'Analysing',
            CloseDate = Date.today()
        );
        insert opp;

        Services__c svc = new Services__c(
            Name          = 'Servicio Auto',
            Account__c    = acc.Id,
            Oportunidad__c= opp.Id,
            Precio__c     = 2000,
            Payments__c   = 1
        );
        insert svc;
        return svc;
    }

    private static Account buildAccount() {
        Id personRt = rtId('Account', 'PersonAccount');

        Account acc;
        if (personRt != null) {
            acc = new Account(
                FirstName       = 'Auto',
                LastName        = 'Tester',
                PersonEmail     = 'auto@test.com',
                PersonBirthdate = Date.today().addYears(-30),
                RecordTypeId    = personRt
            );
        } else {
            acc = new Account(
                Name  = 'Auto Tester',
                Phone = '600000000'
            );
        }

        insert acc;
        return acc;
    }

    private static PaymentService.PaymentDTO baseDto() {
        Services__c svc = serviceWithAccount();

        PaymentService.PaymentDTO dto = new PaymentService.PaymentDTO();
        dto.serviceId = svc.Id;
        dto.accountId = svc.Account__c;
        dto.amount = 100;
        dto.paymentMethod = '01';
        return dto;
    }

    @IsTest
    static void testNewPayment_AppliesDefaults() {
        PaymentService.PaymentDTO dto = baseDto();
        dto.status = null;
        dto.paymentDate = null;

        PaymentService.PaymentServiceInterface service = newService();

        Payment__c result = service.newPayment(dto);

        System.assertNotEquals(null, result,
        'Debe devolverse un Payment');
        System.assertEquals(Date.today(), result.PaymentDate__c,
        'Debe asignarse la fecha de hoy por defecto');
        System.assertEquals('01', result.Status__c,
        'El estado por defecto debe ser 01');
        System.assertEquals(dto.amount, result.PaymentAmount__c,
        'Debe trasladarse el importe');
    }

    @IsTest
    static void testNewPayments_TranslatesExtras() {
        PaymentService.PaymentDTO dto1 = baseDto();
        dto1.extras.put('ScheduledDate__c', Date.today().addDays(3));

        PaymentService.PaymentDTO dto2 = baseDto();
        dto2.paymentDate = Date.today().addDays(10);
        dto2.status = '02';

        PaymentService.PaymentServiceInterface service = newService();

        List<Payment__c> records = service.newPayments(new List<PaymentService.PaymentDTO>{ dto1, dto2 });

        System.assertEquals(2, records.size(),
        'Debe devolver una entrada por cada DTO');
        System.assertEquals(dto1.extras.get('ScheduledDate__c'), records[0].ScheduledDate__c,
        'Debe copiar el extra coincidente');
        System.assertEquals(dto2.paymentDate, records[1].PaymentDate__c,
        'Debe respetar la fecha indicada en el DTO');
        System.assertEquals('02', records[1].Status__c,
        'Debe respetar el estado indicado en el DTO');
    }

    @IsTest
    static void testCreateAndCommit_SingleDto() {
        PaymentService.PaymentDTO dto = baseDto();
        dto.paymentDate = Date.today().addDays(1);

        PaymentService.PaymentServiceInterface service = newService();

        Integer antes = [SELECT COUNT() FROM Payment__c];

        Test.startTest();
        Map<String, Object> resultado = service.createAndCommit(dto);
        Test.stopTest();

        Integer despues = [SELECT COUNT() FROM Payment__c];
        System.assertEquals(true, resultado.get('success'),
        'createAndCommit debe indicar éxito');
        System.assertEquals(antes + 1, despues,
        'Debe haberse insertado exactamente un registro');
        List<Id> ids = (List<Id>)resultado.get('paymentIds');
        System.assertEquals(1, ids.size(),
        'Debe retornar el identificador creado');
    }

    @IsTest
    static void testCreateAndCommit_ListDtos() {
        PaymentService.PaymentDTO dto1 = baseDto();
        PaymentService.PaymentDTO dto2 = baseDto();
        dto2.amount = 300;

        PaymentService.PaymentServiceInterface service = newService();

        Integer antes = [SELECT COUNT() FROM Payment__c];

        Test.startTest();
        Map<String, Object> resultado = service.createAndCommit(new List<PaymentService.PaymentDTO>{ dto1, dto2 });
        Test.stopTest();

        Integer despues = [SELECT COUNT() FROM Payment__c];
        System.assertEquals(true, resultado.get('success'),
        'createAndCommit debe finalizar correctamente');
        System.assertEquals(antes + 2, despues,
        'Se deben insertar todos los pagos');
        List<Id> ids = (List<Id>)resultado.get('paymentIds');
        System.assertEquals(2, ids.size(),
        'Se deben devolver los identificadores de ambos registros');
    }

    @IsTest
    static void testCreateAndCommit_InvalidDto() {
        PaymentService.PaymentDTO dto = new PaymentService.PaymentDTO();
        dto.amount = 100;

        PaymentService.PaymentServiceInterface service = newService();

        Boolean lanzada = false;
        try {
            service.createAndCommit(dto);
        } catch (IllegalArgumentException e) {
            lanzada = true;
        }

        System.assertEquals(true, lanzada,
        'Debe lanzarse una excepción cuando faltan campos obligatorios');
    }
    
    @IsTest
    static void testEnqueueRevisoIntegration_NullEmpty() {
        Test.startTest();
        PaymentService.enqueueRevisoIntegration(null);
        PaymentService.enqueueRevisoIntegration(new List<Id>());
        Test.stopTest();
        
        System.assertEquals(0, Limits.getQueueableJobs(),
        'No debería encolarse ningún job');
    }
    
    @IsTest
    static void testEnqueueRevisoIntegration_Batch() {
        Id sample = [SELECT Id FROM Payment__c LIMIT 1].Id;
        List<Id> ids = new List<Id>();
        for (Integer i = 0; i < 52; i++) ids.add(sample);
        
        Test.startTest();
        PaymentService.enqueueRevisoIntegration(ids);
        Test.stopTest();
        
        Integer jobs = [
        SELECT COUNT()
          FROM AsyncApexJob
         WHERE CreatedDate = TODAY                
           AND (JobType = 'BatchApex' OR JobType = 'Queueable')
    ];
        System.assert(jobs > 0,
        'Se debe haber creado al menos un Batch o Queueable Apex');
    }
    @IsTest
    static void testUpdatePaymentDate_SetsDateOnTransition() {
        Payment__c oldPayment = makePaymentRecord('02');
        Payment__c newPayment = oldPayment.clone(true, true, false, false);
        newPayment.Status__c = '03';
        newPayment.PaymentDate__c = null;

        PaymentService.updatePaymentDate(
            new List<Payment__c>{ newPayment },
            new Map<Id, Payment__c>{ oldPayment.Id => oldPayment }
        );

        System.assertEquals(Date.today(), newPayment.PaymentDate__c,
            'Debe poner fecha al pasar a cobrado.');
    }

    @IsTest
    static void testSetSummaryStatus_FillsPendingList() {
        Services__c svc = serviceWithAccount();

        Payment__c pending = new Payment__c(
            Service__c = svc.Id,
            Status__c = '01',
            PaymentMethod__c = '01',
            PaymentAmount__c = 50,
            ScheduledDate__c = Date.today().addDays(5)
        );
        insert pending;

        Payment__c working = new Payment__c(
            Service__c = svc.Id,
            Status__c = '02'
        );

        PaymentService.setSummaryStatus(
            new List<Payment__c>{ working },
            new Map<Id, Payment__c>()
        );

        System.assertNotEquals(null, working.SummaryStatus__c,
            'Debe rellenar el SummaryStatus.');
        System.assertEquals(true, working.SummaryStatus__c.contains(System.Label.PendingPayments),
            'Debe incluir el texto de pagos pendientes.');
    }

    @IsTest
    static void testUpdateParentPedido_PerformsUpdate() {
        RevisoPedido__c ped = new RevisoPedido__c(
            Clase_Servicio__c = 'IP',
            Departamento__c = '1 - Barcelona'
        );
        insert ped;

        Payment__c payment = new Payment__c(
            Pedido__c = ped.Id,
            Account__c = [SELECT Id FROM Account LIMIT 1].Id,
            Status__c = '02',
            PaymentMethod__c = '01',
            PaymentAmount__c = 10
        );

        Integer dmlBefore = Limits.getDmlStatements();

        PaymentService.updateParentPedido(new List<Payment__c>{ payment });

        System.assert(Limits.getDmlStatements() > dmlBefore,
            'Debe ejecutar una actualización sobre el pedido asociado.');
    }

    @IsTest
    static void testEnqueueRevisoRefund_NullEmpty() {
        Integer before = Limits.getQueueableJobs();
        PaymentService.enqueueRevisoRefund(null);
        PaymentService.enqueueRevisoRefund(new List<Id>());
        System.assertEquals(before, Limits.getQueueableJobs(),
            'No debe encolar jobs para listas nulas o vacías.');
    }

    @IsTest
    static void testEnqueueRevisoRefund_Batch() {
        Id sample = [SELECT Id FROM Payment__c LIMIT 1].Id;
        List<Id> ids = new List<Id>();
        for (Integer i = 0; i < 35; i++) ids.add(sample);

        Test.startTest();
        PaymentService.enqueueRevisoRefund(ids);
        Test.stopTest();

        Integer jobs = [
            SELECT COUNT()
            FROM AsyncApexJob
            WHERE CreatedDate = TODAY
            AND JobType = 'Queueable'
        ];

        System.assert(jobs > 0,
            'Debe encolarse al menos un job de reembolso.');
    }

    private static Payment__c makePaymentRecord(String status) {
        Services__c svc = serviceWithAccount();
        Payment__c p = new Payment__c(
            Service__c = svc.Id,
            Account__c = svc.Account__c,
            Status__c = status,
            PaymentMethod__c = '01',
            PaymentAmount__c = 10
        );
        insert p;
        return p;
    }
}