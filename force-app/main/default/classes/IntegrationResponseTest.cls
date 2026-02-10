@isTest
private class IntegrationResponseTest {
    
    @isTest
    static void testDefaultConstructor() {
        IntegrationResponse response = new IntegrationResponse();
        
        System.assertEquals(null, response.success, 'Success should be null by default');
        System.assertEquals(null, response.message, 'Message should be null by default');
        System.assertEquals(null, response.errorCode, 'Error code should be null by default');
    }
    
    @isTest
    static void testParameterizedConstructor() {
        Boolean success = true;
        String message = 'Test message';
        String errorCode = 'TEST_ERROR';
        
        IntegrationResponse response = new IntegrationResponse(success, message, errorCode);
        
        System.assertEquals(success, response.success, 'Success should match input');
        System.assertEquals(message, response.message, 'Message should match input');
        System.assertEquals(errorCode, response.errorCode, 'Error code should match input');
    }
    
    @isTest
    static void testOkMethod() {
        String message = 'Success message';
        
        IntegrationResponse response = IntegrationResponse.ok(message);
        
        System.assertEquals(true, response.success, 'Success should be true');
        System.assertEquals(message, response.message, 'Message should match input');
        System.assertEquals(null, response.errorCode, 'Error code should be null');
    }
    
    @isTest
    static void testFailMethod() {
        String message = 'Error message';
        String errorCode = 'TEST_ERROR';
        
        IntegrationResponse response = IntegrationResponse.fail(errorCode, message);
        
        System.assertEquals(false, response.success, 'Success should be false');
        System.assertEquals(message, response.message, 'Message should match input');
        System.assertEquals(errorCode, response.errorCode, 'Error code should match input');
    }
    
    @isTest
    static void testIsOkMethod() {
        IntegrationResponse successResponse = new IntegrationResponse(true, 'Success', null);
        IntegrationResponse failureResponse = new IntegrationResponse(false, 'Failure', 'ERROR');
        
        System.assertEquals(true, successResponse.isOk(), 'isOk should return true for success response');
        System.assertEquals(false, failureResponse.isOk(), 'isOk should return false for failure response');
    }
    
    @isTest
    static void testIsErrorMethod() {
        IntegrationResponse successResponse = new IntegrationResponse(true, 'Success', null);
        IntegrationResponse failureResponse = new IntegrationResponse(false, 'Failure', 'ERROR');
        
        System.assertEquals(false, successResponse.isError(), 'isError should return false for success response');
        System.assertEquals(true, failureResponse.isError(), 'isError should return true for failure response');
    }
    
    @isTest
    static void testToStringMethod() {
        IntegrationResponse response = new IntegrationResponse(true, 'Test message', 'TEST_CODE');
        String jsonString = response.toString();
        
        // Verify the JSON string contains all the expected fields
        System.assert(jsonString.contains('"success":true'), 'JSON should contain success field');
        System.assert(jsonString.contains('"message":"Test message"'), 'JSON should contain message field');
        System.assert(jsonString.contains('"errorCode":"TEST_CODE"'), 'JSON should contain errorCode field');
    }
}