@IsTest
private class PaymentSelectorTest {

    @TestSetup
    static void setup() {
        Id rt;
        try {
            rt = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Persona física').getRecordTypeId();
        } catch (Exception e) {}

        Account acct = new Account(
            FirstName='Test',
            LastName='Cliente',
            PersonEmail='cliente@test.com',
            Phone='600000000',
            DNI__pc='X0000000A'
        );
        if (rt != null) acct.RecordTypeId = rt;
        insert acct;

        Profile p;
        try { p = [SELECT Id FROM Profile WHERE Name = 'Abogado' LIMIT 1]; } catch (Exception e) {}
        if (p == null) p = [SELECT Id FROM Profile LIMIT 1];

        User lawyer = new User(
            Username='lawyer'+Math.random()+'@test.com',
            Email='lawyer@test.com',
            LastName='Bufete',
            FirstName='Test',
            Alias='tbufe',
            TimeZoneSidKey='Europe/Madrid',
            LocaleSidKey='es_ES',
            LanguageLocaleKey='es',
            EmailEncodingKey='UTF-8',
            ProfileId=p.Id,
            City_custom__c='Barcelona'
        );
        insert lawyer;

        Opportunity opp = new Opportunity(
            Name='Opp',
            StageName='Prospecting',
            CloseDate=Date.today().addDays(10)
        );
        insert opp;

        Services__c svc = new Services__c(
            Precio__c=150,
            ContractLawyer__c=lawyer.Id,
            Oportunidad__c=opp.Id
        );
        insert svc;

        RevisoPedido__c ped = new RevisoPedido__c(
            Clase_Servicio__c='IP',
            Departamento__c='1 - Barcelona',
            productNumber__c='PN-001'
        );
        insert ped;

        insert new List<Payment__c>{
            new Payment__c(
                Account__c=acct.Id,
                Pedido__c=ped.Id,
                Service__c=svc.Id,
                PaymentAmount__c=181.50,
                PaymentDate__c=Date.today(),
                PaymentMethod__c='01',
                Stripe_Fee__c=0
            ),
            new Payment__c(
                Account__c=acct.Id,
                Pedido__c=ped.Id,
                Service__c=svc.Id,
                PaymentAmount__c=90,
                PaymentDate__c=Date.today(),
                PaymentMethod__c='01',
                Stripe_Fee__c=0
            )
        };
    }

    @IsTest
    static void testSelectById_returnsRecords() {
        List<Payment__c> all = [SELECT Id FROM Payment__c];
        Set<Id> ids = new Set<Id>();
        for (Payment__c p : all) ids.add(p.Id);
        PaymentSelector sel = new PaymentSelector();
        System.assertEquals(all.size(), sel.selectById(ids).size());
    }

    @IsTest
    static void testSelectForRevisoProcessing_noFilter_returnsRecord() {
        Payment__c p = [SELECT Id FROM Payment__c LIMIT 1];
        PaymentSelector sel = new PaymentSelector();
        System.assertEquals(1, sel.selectForRevisoProcessing(new Set<Id>{p.Id}, null).size());
    }

    @IsTest
    static void testSelectForRevisoProcessing_withFilter_noMatch_returnsEmpty() {
        Payment__c p = [SELECT Id FROM Payment__c LIMIT 1];
        PaymentSelector sel = new PaymentSelector();
        System.assertEquals(0, sel.selectForRevisoProcessing(new Set<Id>{p.Id}, 'NO_MATCH').size());
    }

    @IsTest
    static void testSelectForRevisoProcessing_emptyIds_returnsEmpty() {
        PaymentSelector sel = new PaymentSelector();
        System.assertEquals(0, sel.selectForRevisoProcessing(new Set<Id>(), null).size());
    }

    @IsTest
    static void testSelectForInvoicePdf_null_returnsNull() {
        PaymentSelector sel = new PaymentSelector();
        System.assertEquals(null, sel.selectForInvoicePdf(null));
    }

    @IsTest
    static void testSelectForInvoicePdf_valid_returnsPayment() {
        Payment__c p = [SELECT Id FROM Payment__c LIMIT 1];
        PaymentSelector sel = new PaymentSelector();
        System.assertEquals(p.Id, sel.selectForInvoicePdf(p.Id).Id);
    }
}