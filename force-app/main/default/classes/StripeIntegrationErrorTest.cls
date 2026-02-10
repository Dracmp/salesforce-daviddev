@IsTest
private class StripeIntegrationErrorTest {

    @IsTest
    static void testReport_EnrichesContext_NoEmail() {
        Map<String,Object> ctx = new Map<String,Object>{
            'exceptionType' => 'PRESET'
        };

        Exception ex;
        try {
            Integer i = 1 / 0;
        } catch (Exception e) {
            ex = e;
        }
        System.assertNotEquals(null, ex, 'Debe haberse capturado una excepción de prueba');

        Test.startTest();
        StripeIntegrationError.report('step-enrich', ex, ctx, false);
        Test.stopTest();

        System.assertEquals('PRESET', (String)ctx.get('exceptionType'), 'No debe sobrescribirse si ya existe');
        System.assertEquals(true,  ctx.containsKey('errorMessage'));
        System.assertEquals(true,  ctx.containsKey('stackTrace'));
        System.assertEquals(true,  ctx.containsKey('lineNumber'));
        System.assert(String.valueOf(ctx.get('errorMessage')).length() > 0, 'errorMessage no debe venir vacío');
    }

    @IsTest
    static void testReport_WithMessage_Overload_NoEmail() {
        Map<String,Object> ctx = new Map<String,Object>();
        Test.startTest();
        StripeIntegrationError.report('step-overload', 'mensaje directo', ctx, false);
        Test.stopTest();

        System.assertEquals(true, ctx.containsKey('exceptionType'));
        System.assertEquals(true, ctx.containsKey('errorMessage'));
        System.assertEquals(true, ctx.containsKey('stackTrace'));
        System.assertEquals(true, ctx.containsKey('lineNumber'));
    }

    @IsTest
    static void testReport_SendEmail_Path_NoThrow() {
        StripeIntegrationError.setRecipients('qa1@example.com; qa2@example.com');

        Map<String,Object> ctx = new Map<String,Object>{ 'hint' => 'email-path' };

        Test.startTest();
        StripeIntegrationError.report('step-email', new AuraHandledException('boom mail'), ctx, true);
        Test.stopTest();

        System.assert(true, 'El camino con envío de email ha ejecutado sin excepciones.');
    }

    @IsTest
    static void testReport_AddRecipient_Then_SendEmail_NoThrow() {
        StripeIntegrationError.setRecipients('');
        StripeIntegrationError.addRecipient('solo@example.com');

        Map<String,Object> ctx = new Map<String,Object>();
        Test.startTest();
        StripeIntegrationError.report('step-addRecipient', 'msg', ctx, true);
        Test.stopTest();

        System.assert(true, 'addRecipient + send no debe lanzar excepciones.');
    }
}