public class MailgunService {
    public static Response validateAddress(String email) {
        if (String.isBlank(email)) {
            return new Response();
        }

        String endPoint = 'callout:MailgunApi/v4/address/validate?address=' + EncodingUtil.urlEncode(email, 'UTF-8');

        HttpRequest req = new HttpRequest();
        req.setEndPoint(endPoint);
        req.setMethod('GET');

        Http http = new Http();
        HTTPResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            Response deserializedResponse = (Response) JSON.deserialize(res.getBody(), Response.class);
            return deserializedResponse;
        }

        return new Response();
    }

    public class Response {
        String address;
        Boolean is_disposable_address;
        Boolean is_role_address;
        List<String> reason;
        String result;
        @AuraEnabled
        public String risk;
        @AuraEnabled
        public String did_you_mean;
    }
}