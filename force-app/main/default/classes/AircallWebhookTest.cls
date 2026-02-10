@isTest
public class AircallWebhookTest {
    Static testMethod void callCreatedTest(){
            string json = '{"resource":"call","event":"call.created","timestamp":1604492146,"token":"45421ac97bf685b3e6a247654486f663","data":{"id":338230591,"direct_link":"https://api.aircall.io/v1/calls/338230591","direction":"outbound","status":"initial","missed_call_reason":null,"started_at":1604492145,"answered_at":null,"ended_at":null,"duration":0,"hangup_cause":null,"voicemail":null,"recording":null,"asset":null,"raw_digits":"+91 99988 83631","user":{"id":490328,"direct_link":"https://api.aircall.io/v1/users/490328","name":"Ankit Solanki","email":"ankitsolanki.variance+1@gmail.com","available":true,"availability_status":"available"},"number":{"id":217342,"direct_link":"https://api.aircall.io/v1/numbers/217342","name":"Test","digits":"+1 213-214-0452","country":"US","time_zone":"America/Los_Angeles","open":true,"availability_status":"open","is_ivr":true,"live_recording_activated":true,"messages":{"welcome":"https://media-web.aircall.io/tracks/tts/languages/en/voices/Joanna/85a54589f4bac4767f07c3adb4d5bad49602c0e4.mp3","waiting":"https://media-web.aircall.io/tracks/library/bensound-retrosoul.mp3","ivr":"https://media-web.aircall.io/tts/languages/en/voices/Joanna/12b7804bf4c7f971a524773d0d25390840564c82.mp3","voicemail":"https://media-web.aircall.io/tracks/tts/languages/en/voices/Joanna/74ce97ac9772be646ccf5583b92be7248930af18.mp3","closed":"https://media-web.aircall.io/tracks/tts/languages/en/voices/Joanna/e5bc465c2b0595ade98a98500aa6851cb557a663.mp3","callback_later":"https://media-web.aircall.io/tts/languages/en/voices/Joanna/a04a676e475a50791cccbea7faa349dab88c4f05.mp3"}},"archived":false,"teams":[],"comments":[],"tags":[]}}';   
         //As Per Best Practice it is important to instantiate the Rest Context
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/AircallWebhook'; //Request URL
        req.httpMethod = 'POST';
        Blob jsonbody = Blob.valueOf(json);
        req.requestBody = jsonbody;
        RestContext.request = req;
        RestContext.response= res;
        Test.startTest();
        String actual = null;//HttpClass.updateCustomObject();
        AircallWebhook.callCreated();
        Test.stopTest();
        //System.assertEquals('expected value', actual, 'Value is incorrect');
        
		 
    }
    
}