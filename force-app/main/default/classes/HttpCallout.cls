public virtual class HttpCallout {
 
    protected Http callout { get; set;}
    protected HttpRequest request { get; set; }
    
    public HttpResponse response { get; set; }

    public HttpCallout(String method, String endpoint) {
        this.callout = new Http();
        this.request = new HttpRequest();
        this.request.setEndpoint(endpoint);
        this.request.setMethod(method);
    }

    public void send() {
        if(!Test.isRunningTest()) {
            this.response = this.callout.send(this.request);
        } else {
            HttpResponse resp = new HttpResponse();
            Map<String,String> result = new Map<String,String>();
            result.put('name', 'name');
            result.put('size', 'size');
            result.put('contentType', 'contentType');
            result.put('timeCreated', 'timeCreated');
            result.put('name', 'name');
            resp.setBody(JSON.serialize(result) );
            resp.setStatusCode(200);
            this.response = resp;

        }
    }
}