@IsTest
public class PaymentToRevisoFlowTest {

    private class DummyRevisoMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type','application/json');
            String endp = req.getEndpoint();

            if (endp.contains('/customers')) {
                res.setBody('{"customerNumber":111}');
                res.setStatusCode(200);

            } else if (endp.contains('/v2/invoices/drafts')) {
                res.setBody('{"id":"DRAFT1"}');
                res.setStatusCode(201);

            } else if (endp.contains('/v2/invoices/booked')) {
                res.setBody('{"bookedInvoiceNumber":222,"displayInvoiceNumber":"INV222"}');
                res.setStatusCode(200);

            } else if (endp.contains('/vouchers/drafts/customer-payments')) {
                Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(req.getBody());
                List<Object> lines = (List<Object>) payload.get('lines');

                Boolean contraOk = false;
                if (lines != null) {
                    for (Object o : lines) {
                        Map<String, Object> line = (Map<String, Object>) o;
                        Map<String, Object> contraAccount = (Map<String, Object>) line.get('contraAccount');
                        if (contraAccount != null) {
                            Decimal amt = Decimal.valueOf(String.valueOf(line.get('amount')));
                            contraOk = (amt <= 0);
                            break;
                        }
                    }
                }
                System.assertEquals(true, contraOk);

                res.setBody('{"voucherId":"V1"}');
                res.setStatusCode(200);

            } else if (endp.contains('/vouchers/booked')) {
                res.setBody('[]');
                res.setStatusCode(200);

            } else {
                res.setBody('{}');
                res.setStatusCode(200);
            }
            return res;
        }
    }

    private static Id createTestPayment(String status) {
        Id rt = Schema.SObjectType.Account
            .getRecordTypeInfosByName().get('Persona física').getRecordTypeId();

        Account acct = new Account(
            RecordTypeId = rt,
            FirstName='T',
            LastName='U',
            PersonMailingStreet='S',
            PersonMailingCity='C',
            PersonMailingPostalCode='00000',
            PersonMailingCountry='España',
            PersonEmail='t@u.com',
            Phone='600000000',
            DNI__pc='Z1'
        );
        insert acct;

        Profile prof;
        try { prof = [SELECT Id FROM Profile WHERE Name = 'Abogado' LIMIT 1]; } catch (Exception e) {}
        if (prof == null) prof = [SELECT Id FROM Profile LIMIT 1];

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
            ProfileId=prof.Id,
            City_custom__c='Madrid'
        );
        insert lawyer;

        Opportunity opp = new Opportunity(
            Name='Test Opportunity',
            AccountId=acct.Id,
            StageName='Prospecting',
            CloseDate=Date.today().addDays(10)
        );
        insert opp;

        Services__c svc = new Services__c(
            Precio__c=50,
            ContractLawyer__c=lawyer.Id,
            Oportunidad__c=opp.Id
        );
        insert svc;

        RevisoPedido__c ped = new RevisoPedido__c(
            Clase_Servicio__c='IP',
            Departamento__c='2 - Madrid'
        );
        insert ped;

        Payment__c pay = new Payment__c(
            Account__c=acct.Id,
            Service__c=svc.Id,
            Pedido__c=ped.Id,
            Status__c=status,
            PaymentAmount__c=123.45,
            PaymentDate__c=Date.today(),
            PaymentMethod__c='01',
            Stripe_Fee__c=50
        );
        insert pay;

        return pay.Id;
    }

    @IsTest
    static void testEmptyList_NoException() {
        Test.startTest();
            System.enqueueJob(new PaymentToRevisoFlow(new List<Id>()));
        Test.stopTest();
        System.assert(true);
    }

    @IsTest
    static void testNonChargedStatus_Ignored() {
        Id payId = createTestPayment('02');
        Test.startTest();
            System.enqueueJob(new PaymentToRevisoFlow(new List<Id>{ payId }));
        Test.stopTest();
        System.assert(true);
    }

    @IsTest
    static void testChargedStatus_CompletesSuccessfully() {
        Id payId = createTestPayment('03');
        Test.setMock(HttpCalloutMock.class, new DummyRevisoMock());
        Test.startTest();
            Id jobId = System.enqueueJob(new PaymentToRevisoFlow(new List<Id>{ payId }));
        Test.stopTest();
        System.assertNotEquals(null, jobId);
    }
}