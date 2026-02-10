public without sharing class MarketingCloudApiService {
    @AuraEnabled
    public static void sendInteractionEvent(Id interviewId) {

        List<CalculatorInterview__c> interviews = new List<CalculatorInterview__c>{[
            SELECT
                Id,
                AccountId__r.PersonContactId,
                AccountId__r.LifecycleStageHubspot__pc,
                Email__c,
                Nombre__c,
                Apellidos__c,
                BaseReguladora__c,
                toLabel(BuyerPersona__c),
                Edad__c,
                GradoIpAnterior__c,
                GradoIpReconocido__c,
                toLabel(SituacionLaboral__c),
                Plazo__c,
                Profesion__c,
                toLabel(Provincia__c),
                ResultadoGi__c,
                ResultadoIpa__c,
                ResultadoIpt__c,
                TieneIpReconocida__c,
                Contingencia__c
            FROM CalculatorInterview__c
            WHERE Id = :interviewId
        ]};

        if (interviews.isEmpty()) {
            return;
        }

        String token = getAccessToken();

        if (String.isEmpty(token)) {
            return;
        }

        String endPoint = 'callout:MarketingCloudRest/interaction/v1/events';

        HttpRequest req = new HttpRequest();
        req.setEndPoint(endPoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + token);

        JSONGenerator gen = JSON.createGenerator(true);

        System.Domain domainInfo = System.DomainParser.parse(URL.getOrgDomainUrl());
        String suffix = domainInfo.getSandboxName();

        gen.writeStartObject();
        gen.writeStringField('ContactKey', interviews[0].AccountId__r.PersonContactId);
        gen.writeStringField('EventDefinitionKey', 'APIEvent-368dc2ef-0a1a-1f21-fe35-0549e0473574');
        gen.writeFieldName('Data');
        gen.writeStartObject();
        gen.writeStringField('EmailAddress', String.isBlank(interviews[0].Email__c) ? '' : interviews[0].Email__c);
        gen.writeStringField('ContactKey', String.isBlank(interviews[0].AccountId__r.PersonContactId) ? '' : interviews[0].AccountId__r.PersonContactId);
        gen.writeStringField('FirstName', String.isBlank(interviews[0].Nombre__c) ? '' : interviews[0].Nombre__c);
        gen.writeStringField('LastName', String.isBlank(interviews[0].Apellidos__c) ? '' : interviews[0].Apellidos__c);
        gen.writeNumberField('basereguladora', interviews[0].BaseReguladora__c);
        gen.writeStringField('buyerpersona', String.isBlank(interviews[0].BuyerPersona__c) ? '' : interviews[0].BuyerPersona__c);
        gen.writeNumberField('edad', interviews[0].Edad__c);
        gen.writeStringField('gradoipactualbp4', String.isBlank(interviews[0].GradoIpAnterior__c) ? '' : interviews[0].GradoIpAnterior__c);
        gen.writeStringField('gradoreconocidobp3', String.isBlank(interviews[0].GradoIpReconocido__c) ? '' : interviews[0].GradoIpReconocido__c);
        gen.writeStringField('gradoreconocidobp9', String.isBlank(interviews[0].GradoIpReconocido__c) ? '' : interviews[0].GradoIpReconocido__c);
        gen.writeStringField('situacionlaboral', String.isBlank(interviews[0].SituacionLaboral__c) ? '' : interviews[0].SituacionLaboral__c);
        gen.writeStringField('subscriberkey', String.isBlank(interviews[0].AccountId__r.PersonContactId) ? '' : interviews[0].AccountId__r.PersonContactId);
        gen.writeBooleanField('tieneip', String.isNotBlank(interviews[0].TieneIpReconocida__c) && interviews[0].TieneIpReconocida__c == '1' ? true : false);
        gen.writeBooleanField('isSandbox', String.isNotBlank(suffix) ? true : false);
        if (interviews[0].Plazo__c != null) {
            gen.writeDateField('plazo', interviews[0].Plazo__c);
        } else {
            gen.writeStringField('plazo', '1900-01-01');
        }
        gen.writeStringField('profesion', String.isBlank(interviews[0].Profesion__c) ? '' : interviews[0].Profesion__c);
        gen.writeStringField('provincia', String.isBlank(interviews[0].Provincia__c) ? '' : interviews[0].Provincia__c);
        gen.writeNumberField('resultadogi', interviews[0].ResultadoGi__c == null ? 0 : interviews[0].ResultadoGi__c);
        gen.writeNumberField('resultadoipa', interviews[0].ResultadoIpa__c == null ? 0 : interviews[0].ResultadoIpa__c);
        gen.writeNumberField('resultadoipt', interviews[0].ResultadoIpt__c == null ? 0 : interviews[0].ResultadoIpt__c);
        gen.writeStringField('LifecycleStageHubspot', String.isBlank(interviews[0].AccountId__r.LifecycleStageHubspot__pc) ? '' : interviews[0].AccountId__r.LifecycleStageHubspot__pc);
        gen.writeStringField('Contingencia', String.isBlank(interviews[0].Contingencia__c) ? '' : interviews[0].Contingencia__c);
        gen.writeEndObject();
        gen.writeEndObject();

        System.debug(gen.getAsString());

        req.setBody(gen.getAsString());

        Http http = new Http();
        HTTPResponse res = http.send(req);

        if (res.getStatusCode() == 201) {
            System.debug('Todo OK');
            System.debug(res.getBody());
        } else {
            System.debug(res.getBody());
        }
    }

    public static String getAccessToken() {
        String endPoint = 'callout:MarketingCloudAuth';

        HttpRequest req = new HttpRequest();
        req.setEndPoint(endPoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');

        JSONGenerator gen = JSON.createGenerator(true);

        gen.writeStartObject();
        gen.writeStringField('grant_type', 'client_credentials');
        gen.writeStringField('client_id', '{!$Credential.Username}');
        gen.writeStringField('client_secret', '{!$Credential.Password}');
        gen.writeEndObject();

        req.setBody(gen.getAsString());

        Http http = new Http();
        HTTPResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            Authorization deserializedResponse = (Authorization) JSON.deserialize(
                res.getBody(),
                Authorization.class
            );

            return deserializedResponse.access_token;
        } else {
            System.debug(res.getBody());
            return null;
        }
    }

    public class Authorization {
        public String access_token;
    }
}