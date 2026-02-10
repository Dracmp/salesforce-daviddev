@isTest
private class FormDespidoJuryoTest {

    private class NeutrinoApiServiceMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            res.setBody('{"end_date": "2024-11-13"}');
            return res;
        }
    }    

    @isTest
    static void testValidateEmail() {   
        Test.setMock(HttpCalloutMock.class, new NeutrinoApiServiceMock());
     
        Test.startTest();
            FormDespidoJuryoController.validateEmail('testformdespidojuryo@yopmail.com');      
        Test.stopTest();
    }

    @isTest
    static void testValidatePhone() {  
        Test.setMock(HttpCalloutMock.class, new NeutrinoApiServiceMock());
      
        Test.startTest();        
            FormDespidoJuryoController.validatePhone('666752310');    
        Test.stopTest();
    }

    @isTest
    static void testCreateFormSubmission() {        
        Test.startTest();    
            FormDespidoJuryoController.createFormSubmission();        
        Test.stopTest();
    }

    @isTest
    static void testSendInfoCliente() {        
        Test.startTest();        
            FormDespidoJuryoController.sendInfoCliente('testformdespidojuryo@yopmail.com','TestJuryo','LastJuryo','666752310');   
        Test.stopTest();
    }
}