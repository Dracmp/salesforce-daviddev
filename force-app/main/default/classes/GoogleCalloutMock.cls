@isTest
public class GoogleCalloutMock implements HttpCalloutMock {
	public GoogleCalloutMock() {
		
	}

	public HttpResponse respond(HttpRequest req) {
		HttpResponse response = new HttpResponse();
		response.setHeader('Content-Type', 'application/json');
		response.setBody('{"Hello": "World"}');
		response.setStatusCode(200);
		return response;
	}
}