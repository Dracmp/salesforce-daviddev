public inherited sharing virtual class Stripe {

    private static final String AUTH_SETTINGS_SANDBOX_NAME = 'Sandbox';
    private static final String AUTH_SETTINGS_PRODUCTION_NAME = 'Production';
    private static final String AUTHENTICATION_HEADER_NAME = 'Authorization';
    private static final String AUTHENTICATION_HEADER_PREFIX = 'Bearer ';
    private static final String DEFAULT_CURRENCY_CODE = 'eur';
    private static final String CONTENT_TYPE_HEADER_NAME = 'Content-Type';
    private static final String CONTENT_TYPE_URL_ENCODED = 'application/x-www-form-urlencoded';
    private static final String URL_KEY_VALUE_SEPARATOR = '=';
    private static final String RESPONSE_ERROR_SEPARATOR = ' - ';
    private static final String URL_PARAMETER_NEXUS = '&';
    private static final String UTF8_ENCODE = 'UTF-8';
    private static final Integer DEFAULT_TIMEOUT = 120000;
    private static final Integer RESPONSE_CODE_SUCCESS = 200;

    public static StripeSettings__mdt globalSettings {
        get {
            if (globalSettings == null) {
                globalSettings = new Stripe().stripeSettings;
            }
            return globalSettings;
        }
        set;
    }

    public StripeSettings__mdt stripeSettings;
    public Map<String, String> requestParameters;
    public Map<String, String> queryParameters;
    
    public Stripe() {
        setCurrentEnvironmentStripeSettings();
    }

    private void setCurrentEnvironmentStripeSettings() {
        if (Util.IsCurrentEnvironmentSandbox) {
            this.stripeSettings = getStripeSettingsByName(AUTH_SETTINGS_SANDBOX_NAME);
        } else {
            this.stripeSettings = getStripeSettingsByName(AUTH_SETTINGS_PRODUCTION_NAME);
        }
    }

    private StripeSettings__mdt getStripeSettingsByName(String settingsName) {
        return [SELECT BaseURL__c, PrivateKey__c, IsIntegrationEnabled__c FROM StripeSettings__mdt WHERE DeveloperName = :settingsName][0];
    }

    public HttpRequest generateHTTPRequest() {
        HttpRequest request = new HttpRequest();
        request.setHeader(AUTHENTICATION_HEADER_NAME, composeAuthorizationHeader());
        request.setHeader(CONTENT_TYPE_HEADER_NAME, CONTENT_TYPE_URL_ENCODED);
        request.setTimeout(DEFAULT_TIMEOUT);
        if (requestParameters != null && !requestParameters.isEmpty()) {
            request.setBody(generatePayload());
        }
        return request;
    }

    private String composeAuthorizationHeader() {
        return AUTHENTICATION_HEADER_PREFIX + stripeSettings.PrivateKey__c;
    }

    private String generatePayload() {
        String payload = '';
        for (String parameter : requestParameters.keySet()) {
            payload += generateKeyValueEncodedPair(parameter, requestParameters.get(parameter));
        }
        return payload.removeEnd(URL_PARAMETER_NEXUS);
    }

    private String generateKeyValueEncodedPair(String name, String value) {
        return EncodingUtil.urlEncode(name, UTF8_ENCODE) + URL_KEY_VALUE_SEPARATOR + 
                EncodingUtil.urlEncode(value, UTF8_ENCODE) + URL_PARAMETER_NEXUS;
    }

    public String composeEndpoint(String urlPath) {
        String endPoint = stripeSettings.BaseURL__c + urlPath;
        if (queryParameters != null && !queryParameters.isEmpty()) {
            endPoint += getFormattedQueryParameters();
        }
        return endPoint;
    }

    private String getFormattedQueryParameters() {
        String formattedParameters = '?';
        for (String parameterKey : queryParameters.keySet()) {
            formattedParameters += EncodingUtil.urlEncode(parameterKey, UTF8_ENCODE) + URL_KEY_VALUE_SEPARATOR
                    + EncodingUtil.urlEncode(queryParameters.get(parameterKey), UTF8_ENCODE) + URL_PARAMETER_NEXUS;
        }
        return formattedParameters;
    }


    public HttpResponse sendRequest(HttpRequest request) {
        System.debug('Request: ' + request.getBody());
        HttpResponse response = new Http().send(request);
        System.debug('Response: ' + response.getBody());
        if (response.getStatusCode() != RESPONSE_CODE_SUCCESS) {
            throw new StripeException(composeErrorMessage(response));
        }
        return response;
    }

    private String composeErrorMessage(HttpResponse response) {
        return response.getStatusCode() + RESPONSE_ERROR_SEPARATOR + response.getStatus();
    }
}