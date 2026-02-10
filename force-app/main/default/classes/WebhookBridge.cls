public without sharing class WebhookBridge {

    public static void enqueueAsApi(Id accountId, Boolean enable) {
        if (accountId == null) return;
        System.enqueueJob(new ProvisioningBridgeJob(accountId, enable));
    }

    public static void runOrEnqueue(Id accountId, Boolean enable) {
        if (accountId == null) return;
        if (Limits.getQueueableJobs() >= Limits.getLimitQueueableJobs()) {
            // FUTURE ADD: delegate to future when queueable limit reached
            executeProvisioningAsync(accountId, enable);
        } else {
            enqueueAsApi(accountId, enable);
        }
    }

    public static void executeProvisioning(Id accountId, Boolean enable) {
        if (accountId == null) return;
        System.debug(LoggingLevel.WARN, 'BRIDGE: start acc=' + accountId + ' enable=' + enable + ' runAs=' + UserInfo.getUserName());

        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:SF_SELF_API/services/apexrest/internal/provisioning');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader(INTERNAL_TOKEN_HEADER, INTERNAL_TOKEN_VALUE);

        Map<String, Object> payload = new Map<String, Object>{
            'accountId' => accountId,
            'enable'    => enable
        };
        req.setBody(JSON.serialize(payload));

        Http http = new Http();
        HttpResponse res;
        try {
            res = http.send(req);
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 'BRIDGE: callout failed ' + ex.getMessage());
            throw ex;
        }

        System.debug(LoggingLevel.WARN, 'BRIDGE: resp ' + (res == null ? 'null' : res.getStatusCode() + ' ' + res.getBody()));

        if (res == null || res.getStatusCode() >= 400) {
            System.debug(LoggingLevel.WARN,
                'WebhookBridge callout failed: ' +
                (res == null ? 'no response' : res.getStatus() + ' ' + res.getBody()));
        }
    }

    @future(callout=true)
    private static void executeProvisioningAsync(Id accountId, Boolean enable) {
        // FUTURE ADD: async wrapper to avoid callout in transaction with uncommitted work
        executeProvisioning(accountId, enable);
    }

    private class ProvisioningBridgeJob implements Queueable, Database.AllowsCallouts {
        private final Id accountId;
        private final Boolean enable;

        ProvisioningBridgeJob(Id accountId, Boolean enable) {
            this.accountId = accountId;
            this.enable = enable;
        }

        public void execute(QueueableContext qc) {
            executeProvisioning(accountId, enable);
        }
    }

    private static final String INTERNAL_TOKEN_HEADER = 'X-Internal-Token';
    private static final String INTERNAL_TOKEN_VALUE = 'REPLACE_WITH_INTERNAL_TOKEN';
}