@isTest
global class WorkingDaysServiceMock implements HttpCalloutMock {
    // implement this interface method
    global HTTPResponse respond(HTTPRequest req) {
       
        // create a fake response
        HttpResponse res = new HttpResponse();
        res.setBody('{"result": {"end_date": "2022-12-12"}}');
        res.setStatusCode(200);
        return res;
    }
}