public class AirCallRouting {
    //Test class :: AirCallRoutingTest
    public static string baseURL = 'https://api.aircall.io/v1';
    /*public static string apiID = '23b6129592b6834bdcd35f772609d391';
public static string apiToken ='1229608ab9b87590d0581070310eeb58';*/
    //public static string apiID = '73073fe4825c320c9ede9c8de0c6dfee';
    //public static string apiToken ='20d7170ecce58bd636e3234199c4024c';
      public static string apiID = '9386438d7b7312474b7f0351a7fe0468';
      public static string apiToken ='4bc66647becfef25d59f05d9f8f45f53';
    public static Blob headerValue = Blob.valueOf(apiId + ':' + apiToken);
   
    public void transferCall(integer callId,string userID){
        try{
            //system.debug('Call id:: ' + callId + ' :: User Id:: ' + userID);
            HttpRequest request = new HttpRequest();
            request.setMethod('POST');
            request.setEndpoint(baseURL+'/calls/'+callId+'/transfers');
            request.setHeader('Authorization', 'Basic ' + EncodingUtil.base64Encode(headerValue));
            request.setHeader('Accept', '*/*');
            request.setHeader('Content-Type', 'application/json');
            request.setBody('{"number":"'+userID+'"}');
            //request.setBody('{"user_id":"'+userID+'"}');
            HttpResponse response = new http().send(request);
            if (response.getStatusCode() > 204) {
                
            } else {
            testObj__c obj = new testObj__c();
            obj.Name = 'Route call: ' +  callId;
            obj.body__c = string.valueOf(userID);
           	insert obj;
                System.debug('The call is successfully transfered to user: ' +response.getBody());
            }
        }
        catch(Exception ee){
        }
    }
}