@IsTest
private class InternalProvisioningApiTest {

    private static final String TOKEN = 'REPLACE_WITH_INTERNAL_TOKEN';

    private static RestRequest buildRequest(Id accountId, Boolean enableValue, String tokenHeader) {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/internal/provisioning';
        req.httpMethod = 'POST';
        if (tokenHeader != null) {
            req.addHeader('X-Internal-Token', tokenHeader);
        }
        if (accountId != null) {
            Map<String, Object> body = new Map<String, Object>{
                'accountId' => String.valueOf(accountId)
            };
            if (enableValue != null) {
                body.put('enable', enableValue);
            }
            req.requestBody = Blob.valueOf(JSON.serialize(body));
        }
        return req;
    }

    @IsTest
    static void testValidEnableRequest() {
        RestContext.request  = buildRequest(Id.valueOf('001000000000003AAA'), true, TOKEN);
        RestContext.response = new RestResponse();

        InternalProvisioningApi.post();

        System.assertEquals(204, RestContext.response.statusCode);
        System.assertEquals(1, Limits.getQueueableJobs());
    }

    @IsTest
    static void testValidDisableRequest() {
        RestContext.request  = buildRequest(Id.valueOf('001000000000004AAA'), false, TOKEN);
        RestContext.response = new RestResponse();

        InternalProvisioningApi.post();

        System.assertEquals(204, RestContext.response.statusCode);
        System.assertEquals(1, Limits.getQueueableJobs());
    }

    @IsTest
    static void testDefaultEnableWhenMissing() {
        RestContext.request  = buildRequest(Id.valueOf('001000000000005AAA'), null, TOKEN);
        RestContext.response = new RestResponse();

        InternalProvisioningApi.post();

        System.assertEquals(204, RestContext.response.statusCode);
        System.assertEquals(1, Limits.getQueueableJobs());
    }

    @IsTest
    static void testInvalidTokenReturns403() {
        RestContext.request  = buildRequest(Id.valueOf('001000000000006AAA'), true, 'invalid');
        RestContext.response = new RestResponse();

        InternalProvisioningApi.post();

        System.assertEquals(403, RestContext.response.statusCode);
        System.assertEquals(0, Limits.getQueueableJobs());
    }

    @IsTest
    static void testMissingBodyReturns400() {
        RestContext.request  = new RestRequest();
        RestContext.request.requestURI = '/services/apexrest/internal/provisioning';
        RestContext.request.httpMethod = 'POST';
        RestContext.request.addHeader('X-Internal-Token', TOKEN);
        RestContext.response = new RestResponse();

        InternalProvisioningApi.post();

        System.assertEquals(400, RestContext.response.statusCode);
        System.assertEquals(0, Limits.getQueueableJobs());
    }
}