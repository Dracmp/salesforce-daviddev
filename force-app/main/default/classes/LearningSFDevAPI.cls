public class LearningSFDevAPI {

public static void getMessages(){ 

HttpRequest req = new HttpRequest();
req.setMethod('GET');
req.setEndpoint('https://api.learnsfdevwithapex.com/messages');

Http http = new Http();
HttpResponse res = http.send(req);
System.debug(res.getBody());
}
}