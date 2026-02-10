@isTest
private class IntegrationRevisoLoggerTest {
    
    @isTest
    static void testLogInfo() {
        String message = 'Test info message';
        Map<String,Object> context = new Map<String,Object>{ 'testKey' => 'testValue' };
        
        Test.startTest();
        IntegrationRevisoLogger.logInfo(message);
        IntegrationRevisoLogger.logInfo(message, context);
        IntegrationRevisoLogger.flushAllLogs();
        Test.stopTest();
        
        // Traemos todos los INFO de nuestro origen
        List<Integration_Log__c> logs = [
            SELECT Id, Log_Level__c, Message__c
            FROM Integration_Log__c
            WHERE Source__c    = 'Reviso Integration'
              AND Log_Level__c = 'INFO'
        ];
        System.assertEquals(2, logs.size(), 'Debe crear 2 entradas INFO');
        for (Integration_Log__c rec : logs) {
            System.assertEquals('INFO', rec.Log_Level__c);
            System.assertEquals(message, rec.Message__c);
        }
    }
    
    @isTest
    static void testLogWarning() {
        String message = 'Test warning message';
        Map<String,Object> context = new Map<String,Object>{ 'testKey' => 'testValue' };
        
        Test.startTest();
        IntegrationRevisoLogger.logWarning(message);
        IntegrationRevisoLogger.logWarning(message, context);
        IntegrationRevisoLogger.flushAllLogs();
        Test.stopTest();
        
        List<Integration_Log__c> logs = [
            SELECT Id, Log_Level__c, Message__c
            FROM Integration_Log__c
            WHERE Source__c    = 'Reviso Integration'
              AND Log_Level__c = 'WARN'
        ];
        System.assertEquals(2, logs.size(), 'Debe crear 2 entradas WARN');
        for (Integration_Log__c rec : logs) {
            System.assertEquals('WARN', rec.Log_Level__c);
        }
    }
    
    @isTest
    static void testLogError() {
        String message = 'Test error message';
        Exception e = new System.DmlException('Test exception');
        Map<String,Object> context = new Map<String,Object>{ 'testKey' => 'testValue' };
        
        Test.startTest();
        IntegrationRevisoLogger.logError(message);
        IntegrationRevisoLogger.logError(message, e);
        IntegrationRevisoLogger.logError(message, e, context);
        Test.stopTest();
        
        List<Integration_Log__c> logs = [
            SELECT Id, Log_Level__c, Message__c, Exception_Type__c, Stack_Trace__c
            FROM Integration_Log__c
            WHERE Source__c    = 'Reviso Integration'
              AND Log_Level__c = 'ERR'
        ];
        System.assertEquals(3, logs.size(), 'Debe crear 3 entradas ERR');
        for (Integration_Log__c rec : logs) {
            System.assertEquals('ERR', rec.Log_Level__c);
        }
    }
    
    @isTest
    static void testLogIntegrationStep() {
        String operation = 'Test Operation';
        IntegrationResponse okResp   = new IntegrationResponse(true,  'Success', null);
        IntegrationResponse failResp = new IntegrationResponse(false, 'Error',   'TEST_ERROR');
        // Incluimos 'operation' en el contexto para que se rellene Operation__c
        Map<String,Object> context = new Map<String,Object>{
            'testKey'   => 'testValue',
            'operation' => operation
        };
        
        Test.startTest();
        IntegrationRevisoLogger.logIntegrationStep(operation, okResp,   context);
        IntegrationRevisoLogger.logIntegrationStep(operation, failResp, context);
        IntegrationRevisoLogger.flushAllLogs();
        Test.stopTest();
        
        List<Integration_Log__c> logs = [
            SELECT Id, Log_Level__c, Message__c, Operation__c
            FROM Integration_Log__c
            WHERE Operation__c = :operation
        ];
        System.assertEquals(2, logs.size(), 'Debe crear 2 entradas de operación');
        for (Integration_Log__c rec : logs) {
            System.assertEquals(operation, rec.Operation__c);
        }
    }
    
    @isTest
    static void testLogWithRelatedRecord() {
        String message   = 'Test message with related record';
        String paymentId = 'a0A000000000001';
        Map<String,Object> context = new Map<String,Object>{ 'paymentId' => paymentId };
        
        Test.startTest();
        IntegrationRevisoLogger.logInfo(message, context);
        IntegrationRevisoLogger.flushAllLogs();
        Test.stopTest();
        
        List<Integration_Log__c> logs = [
            SELECT Id, Related_Record_Id__c, Related_Object__c
            FROM Integration_Log__c
            WHERE Related_Record_Id__c = :paymentId
        ];
        System.assertEquals(1, logs.size(), 'Debe crear 1 entrada relacionada');
        System.assertEquals(paymentId, logs[0].Related_Record_Id__c);
        System.assertEquals('Payment__c', logs[0].Related_Object__c);
    }
    
    @isTest
    static void testLogMessageTruncation() {
        String longMessage = 'A'.repeat(35000);
        
        Test.startTest();
        IntegrationRevisoLogger.logInfo(longMessage);
        IntegrationRevisoLogger.flushAllLogs();
        Test.stopTest();
        
        List<Integration_Log__c> logs = [
            SELECT Id, Message__c
            FROM Integration_Log__c
            WHERE Source__c    = 'Reviso Integration'
              AND Log_Level__c = 'INFO'
        ];
        System.assertEquals(1, logs.size(), 'Debe crear 1 entrada truncada');
        System.assertEquals(32768, logs[0].Message__c.length(),
        'El mensaje debe truncarse a MAX_TEXT_LENGTH');
    }
    
}