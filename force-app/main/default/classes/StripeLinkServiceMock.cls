global class StripeLinkServiceMock implements HttpCalloutMock {
    global HTTPResponse respond(HTTPRequest req) {
        StripeApiService.StripeCheckoutSession cs = new StripeApiService.StripeCheckoutSession();
        cs.id = 'mock';
        cs.url = 'https://www.mock.test';

        HttpResponse res = new HttpResponse();
        res.setHeader('Content-Type', 'application/json');
        res.setBody(JSON.serialize(cs));
        res.setStatusCode(200);

        return res;
    }
}