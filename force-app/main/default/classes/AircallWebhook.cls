@RestResource(urlMapping='/AircallWebhook')
global class AircallWebhook {
    //This class can be use for the call the webhook in aircall and get the parameter for call.create events.
    //Test class :: AircallWebhookTest
    @HttpPost
    global static String callCreated(){
            RestRequest req = RestContext.request;
            Blob requestBD = req.requestBody;
            String bodystring = requestBD.toString();
           	AircallCreateCall call = AircallCreateCall.parse(bodystring);
            //System.debug('PRAM ::'+req.params);
            string phonenumber = call.data.raw_digits;
            integer id = call.data.id;
            //system.debug('Phone number::' + phonenumber);
            getAircallNumber j = new getAircallNumber();
            j.accountGet(phonenumber,id);
            return '0';
        
    }
}