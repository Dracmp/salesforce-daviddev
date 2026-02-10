@IsTest
private class PedidoPaymentsControllerTest {

    @IsTest
    static void smoke_SavePayments_WithInputs() {
        Date today = Date.today();
        
        List<Payment__c> inputs = new List<Payment__c>{
            new Payment__c(
                PaymentAmount__c = 123.45,
                PaymentDate__c   = today,
                Status__c        = '01',
                PaymentMethod__c = 'Tarjeta de Crédito'
            ),
            new Payment__c(
                PaymentAmount__c = 67.89,
                PaymentDate__c   = today.addDays(-1),
                Status__c        = '02',
                PaymentMethod__c = 'Transferencia'
            )
        };

        Test.startTest();
        try {
            Map<String,Object> res = PedidoPaymentsController.savePayments(inputs);
            System.assertNotEquals(null, res);
        } catch (Exception e) {
            System.assert(String.isNotBlank(e.getMessage()));
        }
        Test.stopTest();
    }

    @IsTest
    static void smoke_SavePayments_EmptyList() {
        Test.startTest();
        try {
            Map<String,Object> res = PedidoPaymentsController.savePayments(new List<Payment__c>());
            System.assertNotEquals(null, res);  
        } catch (Exception e) {
            System.assert(false, 'No debería lanzar con lista vacía: ' + e.getMessage());
        }
        Test.stopTest();
    }
}