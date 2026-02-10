@isTest
global class NeutrinoApiServiceMock implements HttpCalloutMock {
    // implement this interface method
    global HTTPResponse respond(HTTPRequest req) {
       
        // create a fake response
        HttpResponse res = new HttpResponse();
        res.setBody('{"valid": true}');
        res.setStatusCode(200);
        return res;
    }
}