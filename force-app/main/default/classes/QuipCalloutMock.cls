@isTest
public class QuipCalloutMock implements HttpCalloutMock {
	Boolean isMultiple;

	public QuipCalloutMock (Boolean isMultiple) {
		this.isMultiple = isMultiple;
	}

	public HTTPResponse respond(HTTPRequest request) {
		HttpResponse myResponse = new HttpResponse();
        myResponse.setHeader('Content-Type', 'application/json');
        if (isMultiple) {
        	myResponse.setBody('{   "CUJAAAjQ4bX": {     "thread": {       "author_id": "fBRAEAUR1rN",       "thread_class": "document",       "id": "CUJAAAjQ4bX",       "created_usec": 1520335632149370,       "updated_usec": 1520436793957522,       "title": "Test Title 2",       "link": "https://antonintegrationtest.quip.com/qhOyAzYG7Eeo",       "type": "document"     },     "user_ids": [       "fBRAEAUR1rN"     ],     "shared_folder_ids": [       "QcAAOACktRW"     ],     "expanded_user_ids": [       "fBRAEAUR1rN",       "UBZAEAgTgFn",       "fQSAEApzwmV",       "bJdAEACk1ef"     ],     "invited_user_emails": [],     "html": ""   },   "KdOAAA03Jar": {     "thread": {       "author_id": "fBRAEAUR1rN",       "thread_class": "document",       "id": "KdOAAA03Jar",       "created_usec": 1520338355746421,       "updated_usec": 1520444214888951,       "title": "Test Title 2 (Actual)",       "link": "https://antonintegrationtest.quip.com/MaarADqxacWY",       "type": "document"     },     "user_ids": [       "fBRAEAUR1rN"     ],     "shared_folder_ids": [],     "expanded_user_ids": [       "fBRAEAUR1rN"     ],     "invited_user_emails": [],     "html": ""   },   "ZUBAAAXi9v8": {     "thread": {       "author_id": "fBRAEAUR1rN",       "thread_class": "document",       "id": "ZUBAAAXi9v8",       "created_usec": 1520248021487970,       "updated_usec": 1520437350630835,       "title": "Test Title 3",       "sharing": {         "public": "EDIT"       },       "link": "https://antonintegrationtest.quip.com/DetEAzawSAiM",       "type": "document"     },     "user_ids": [       "fBRAEAUR1rN"     ],     "shared_folder_ids": [       "QcAAOACktRW"     ],     "expanded_user_ids": [       "fBRAEAUR1rN",       "bJdAEACk1ef",       "UBZAEAgTgFn",       "fQSAEApzwmV"     ],     "invited_user_emails": [],     "html": ""   } }');
        } else {
        	myResponse.setBody( '{"thread":{"author_id":"fBRAEAUR1rN","thread_class":"document","id":"CATAAAcSu7W","created_usec":1520433440188632,"updated_usec":1520434178583367,"title":"Hello","link":"https://antonintegrationtest.quip.com/M1iUAIbVCg6C","type":"document"},"user_ids":["fBRAEAUR1rN"],"shared_folder_ids":["QcAAOACktRW"],"expanded_user_ids":["fBRAEAUR1rN","bJdAEACk1ef","fQSAEApzwmV","UBZAEAgTgFn"],"invited_user_emails":[],"html":"<p>Hello</p>"}' );
        }
        myResponse.setStatusCode(200);  
        return myResponse;
    }

}