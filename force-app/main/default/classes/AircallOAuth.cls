public class AircallOAuth {
    //Test class :: AircallOAuthTest
    public void AircallOAuthcall(){
        //Authentication in aircall
        try{
            httpRequest request = new httpRequest();
            request.setMethod('GET');
            request.setEndpoint('https://api.aircall.io/v1');
            /*string apiID = '23b6129592b6834bdcd35f772609d391';
			string apiToken ='1229608ab9b87590d0581070310eeb58';
            string apiID = '73073fe4825c320c9ede9c8de0c6dfee';
            string apiToken ='20d7170ecce58bd636e3234199c4024c';*/
            string apiID = '9386438d7b7312474b7f0351a7fe0468';
            string apiToken ='4bc66647becfef25d59f05d9f8f45f53';
            Blob headerValue = Blob.valueOf(apiId + ':' + apiToken);
            request.setHeader('Authorization', 'Basic ' + EncodingUtil.base64Encode(headerValue));
            request.setHeader('Accept', '*/*');
            request.setHeader('Content-Type', 'application/json');
            HttpResponse response = new http().send(request);
            if(response.getStatusCode() > 204){
                //ErrorLog objAddErrorLog = new ErrorLog();
            	//objAddErrorLog.addErrorLog(response.getStatus(),String.valueOf(response.getStatusCode()), 'AircallOAuth', 'AircallOAuthcall');
            }
        }
        catch(Exception ee){
            //ErrorLog objAddErrorLog = new ErrorLog();
            //objAddErrorLog.addErrorLog(ee.getMessage(), ee.getStackTraceString(), 'AircallOAuth', 'AircallOAuthcall');
        }
        //system.debug(response.getBody());
        //Get response body
        //MAP<String, Object> getResponse =  (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
        //system.debug(getResponse.get('company'));
    }
}