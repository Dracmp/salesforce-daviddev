public class NeutrinoApiService {
    public static EmailValidationResponse validateEmail(String email) {
        if (String.isBlank(email)) {
            return new EmailValidationResponse();
        }

        String endPoint =
            'callout:NeutrinoApi/email-validate?email=' +
            EncodingUtil.urlEncode(email, 'UTF-8') +
            '&fix-typos=false';

        HttpRequest req = new HttpRequest();
        req.setEndPoint(endPoint);
        req.setMethod('GET');
        req.setHeader('user-id', '{!$Credential.Username}');
        req.setHeader('api-key', '{!$Credential.Password}');

        Http http = new Http();
        HTTPResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            EmailValidationResponse deserializedResponse = (EmailValidationResponse) JSON.deserialize(
                res.getBody(),
                EmailValidationResponse.class
            );
            return deserializedResponse;
        }

        return new EmailValidationResponse();
    }

    public static PhoneValidationResponse validatePhone(String phone, String countryCode) {
        if (String.isBlank(phone)) {
            return new PhoneValidationResponse();
        }

        String endPoint =
            'callout:NeutrinoApi/phone-validate?number=' +
            EncodingUtil.urlEncode(phone, 'UTF-8') +
            '&country-code=' +
            EncodingUtil.urlEncode(countryCode, 'UTF-8');

        HttpRequest req = new HttpRequest();
        req.setEndPoint(endPoint);
        req.setMethod('GET');
        req.setHeader('user-id', '{!$Credential.Username}');
        req.setHeader('api-key', '{!$Credential.Password}');

        Http http = new Http();
        HTTPResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            PhoneValidationResponse deserializedResponse = (PhoneValidationResponse) JSON.deserialize(
                res.getBody(),
                PhoneValidationResponse.class
            );
            return deserializedResponse;
        }

        return new PhoneValidationResponse();
    }

    public class EmailValidationResponse {
        @AuraEnabled
        public Boolean valid;
    }

    public class PhoneValidationResponse {
        @AuraEnabled
        public Boolean valid;
    }
}