@RestResource(urlMapping='/internal/provisioning')
global with sharing class InternalProvisioningApi {
    @HttpPost
    global static void post() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;

        try {
            if (!validateInternalToken(req)) {
                if (res != null) res.statusCode = 403;
                System.debug(LoggingLevel.ERROR, 'InternalProvisioningApi blocked due to invalid token');
                return;
            }

            if (req == null || req.requestBody == null) {
                if (res != null) res.statusCode = 400;
                return;
            }

            Map<String, Object> body =
                (Map<String, Object>) JSON.deserializeUntyped(req.requestBody.toString());

            Id accountId   = body != null ? (Id) body.get('accountId') : null;
            Boolean enable = (body != null && body.containsKey('enable')) ? (Boolean) body.get('enable') : true;

            System.debug(LoggingLevel.INFO, 'InternalProvisioningApi running as: ' + UserInfo.getUserName() + ' enable=' + enable);

            if (accountId == null) {
                if (res != null) res.statusCode = 400;
                return;
            }

            if (enable)  StripeUserJob.enqueueEnableAccess(accountId);
            else         StripeUserJob.enqueueDisableAccess(accountId);

            if (res != null) res.statusCode = 204;
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 'InternalProvisioningApi error: ' + ex.getMessage());
            if (res != null) res.statusCode = 500;
            throw ex;
        }
    }

    private static Boolean validateInternalToken(RestRequest req) {
        if (req == null || req.headers == null) return false;
        String provided = req.headers.get(INTERNAL_TOKEN_HEADER);
        return !String.isBlank(provided) && provided == INTERNAL_TOKEN_VALUE;
    }

    private static final String INTERNAL_TOKEN_HEADER = 'X-Internal-Token';
    private static final String INTERNAL_TOKEN_VALUE = 'REPLACE_WITH_INTERNAL_TOKEN';
}