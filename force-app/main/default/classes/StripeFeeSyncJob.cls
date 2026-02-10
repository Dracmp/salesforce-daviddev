public without sharing class StripeFeeSyncJob implements Queueable, Database.AllowsCallouts {
    
    private static final String STRIPE_NAMED_CREDENTIAL = resolveNamedCredential();
    private static final String STRIPE_API_VERSION      = '2023-10-16';
    private static final String STATUS_CHARGED          = '03';
    
    private final Id paymentId;
    private final String chargeId;
    private final String paymentIntentId;
    private final String invoiceId;
    private final Integer attempt;
    private final Id provisioningAccountId;
    private final Boolean provisioningEnable;
    
    public StripeFeeSyncJob(Id paymentId, String chargeId, String paymentIntentId) {
        this(paymentId, chargeId, paymentIntentId, null, null, null, 1);
    }
    public StripeFeeSyncJob(Id paymentId, String chargeId, String paymentIntentId, Integer attempt) {
        this(paymentId, chargeId, paymentIntentId, null, null, null, attempt);
    }
    public StripeFeeSyncJob(
        Id paymentId,
    String chargeId,
    String paymentIntentId,
    Id provisioningAccountId,
    Boolean provisioningEnable
    ) {
        this(paymentId, chargeId, paymentIntentId, null, provisioningAccountId, provisioningEnable, 1);
    }
    public StripeFeeSyncJob(
        Id paymentId,
    String chargeId,
    String paymentIntentId,
    String invoiceId,
    Id provisioningAccountId,
    Boolean provisioningEnable
    ) {
        this(paymentId, chargeId, paymentIntentId, invoiceId, provisioningAccountId, provisioningEnable, 1);
    }
    private StripeFeeSyncJob(
        Id paymentId,
    String chargeId,
    String paymentIntentId,
    String invoiceId,
    Id provisioningAccountId,
    Boolean provisioningEnable,
    Integer attempt
    ) {
        this.paymentId             = paymentId;
        this.chargeId              = chargeId;
        this.paymentIntentId       = paymentIntentId;
        this.invoiceId             = invoiceId;
        this.provisioningAccountId = provisioningAccountId;
        this.provisioningEnable    = provisioningEnable;
        this.attempt               = (attempt == null) ? 1 : attempt;
    }
    
    public void execute(QueueableContext qc) {
        Boolean shouldChainProvisioning = provisioningAccountId != null;
        Boolean provisioningReady = false;
        Boolean requeued = false;
        
        List<Payment__c> payments = [
            SELECT Id, Stripe_Fee__c, PaymentAmount__c, Status__c, PaymentDate__c
            FROM Payment__c
            WHERE Id = :paymentId
            LIMIT 1
        ];
        if (payments.isEmpty()) {
            if (attempt < 2) {
                System.enqueueJob(new StripeFeeSyncJob(
                    paymentId,
                chargeId,
                paymentIntentId,
                invoiceId,
                provisioningAccountId,
                provisioningEnable,
                attempt + 1
                    ));
                requeued = true;
            } else {
                System.debug(LoggingLevel.WARN,
                'StripeFeeSyncJob: Payment not found for Id ' + paymentId + ' after attempt ' + attempt);
            }
            finishProvisioning(shouldChainProvisioning, provisioningReady, requeued);
            return;
        }
        
        Payment__c p = payments[0];
        if (
            p.Stripe_Fee__c != null &&
            p.PaymentAmount__c != null &&
            p.Status__c == STATUS_CHARGED &&
            p.PaymentDate__c != null
        ) {
            provisioningReady = true;
            finishProvisioning(shouldChainProvisioning, provisioningReady, requeued);
            return;
        }
        
        try {
            Totals t = fetchTotals(chargeId, paymentIntentId);
            if (t == null) {
                throw new CalloutException('No se pudieron obtener totales desde Stripe');
            }
            
            List<Payment__c> paymentsToLock = [
                SELECT Id, Stripe_Fee__c, PaymentAmount__c, Status__c, PaymentDate__c
                FROM Payment__c
                WHERE Id = :paymentId
                LIMIT 1
                FOR UPDATE
            ];
            if (paymentsToLock.isEmpty()) {
                return;
            }
            
            Payment__c paymentToUpdate = paymentsToLock[0];
            if (
                paymentToUpdate.Stripe_Fee__c != null &&
                paymentToUpdate.PaymentAmount__c != null &&
                paymentToUpdate.Status__c == STATUS_CHARGED &&
                paymentToUpdate.PaymentDate__c != null
            ) {
                return;
            }
            
            Payment__c paymentUpdate = new Payment__c(Id = paymentId);
            Boolean hasChanges = false;
            
            if (paymentToUpdate.Stripe_Fee__c == null && t.fee != null) {
                paymentUpdate.Stripe_Fee__c = t.fee;
                hasChanges = true;
            }
            if (paymentToUpdate.PaymentAmount__c == null && t.net != null) {
                paymentUpdate.PaymentAmount__c = t.net;
                hasChanges = true;
            }
            if (paymentToUpdate.Status__c != STATUS_CHARGED) {
                paymentUpdate.Status__c = STATUS_CHARGED;
                hasChanges = true;
                if (paymentToUpdate.PaymentDate__c == null) {
                    paymentUpdate.PaymentDate__c = Date.today();
                }
            } else if (paymentToUpdate.PaymentDate__c == null) {
                paymentUpdate.PaymentDate__c = Date.today();
                hasChanges = true;
            }
            
            if (!hasChanges) {
                provisioningReady = true;
                return;
            }
            
            update paymentUpdate;
            provisioningReady = true;
            
        } catch (Exception e) {
            if (attempt < 2) {
                System.enqueueJob(new StripeFeeSyncJob(
                    paymentId,
                chargeId,
                paymentIntentId,
                invoiceId,
                provisioningAccountId,
                provisioningEnable,
                attempt + 1
                    ));
                requeued = true;
            }
        } finally {
            finishProvisioning(shouldChainProvisioning, provisioningReady, requeued);
        }
    }
    
    private void finishProvisioning(Boolean shouldChainProvisioning, Boolean provisioningReady, Boolean requeued) {
        if (!shouldChainProvisioning || !provisioningReady || requeued) {
            return;
        }
        try {
            Boolean enable = (provisioningEnable == null) ? true : provisioningEnable;
            WebhookBridge.runOrEnqueue(provisioningAccountId, enable);
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR,
            'StripeFeeSyncJob provisioning enqueue failed: ' + ex.getMessage());
        }
    }
    
    private class Totals {
        Decimal fee;
        Decimal net;
        Totals(Decimal fee, Decimal net) { this.fee = fee; this.net = net; }
    }
    
    private static String resolveNamedCredential() {
        Organization orgInfo = [
        SELECT IsSandbox
        FROM Organization
        LIMIT 1
    ];
        
        return orgInfo.IsSandbox
            ? 'StripeApiFeeSyncSandbox'
            : 'StripeApiFeeSync';
    }
    
    private Totals fetchTotals(String chId, String piId) {
        if (!String.isBlank(chId)) {
            Totals fromCharge = totalsFromBalanceTransaction(fetchBalanceTransactionByCharge(chId));
            if (fromCharge != null) {
                return fromCharge;
            }
        }
        if (!String.isBlank(piId)) {
            Totals fromPaymentIntent = fetchTotalsByPaymentIntent(piId);
            if (fromPaymentIntent != null) {
                return fromPaymentIntent;
            }
        }
        if (!String.isBlank(invoiceId)) {
            return fetchTotalsByInvoice(invoiceId);
        }
        return null;
    }
    
    private Map<String, Object> fetchBalanceTransactionByCharge(String chId) {
        Map<String, Object> ch = httpGet('/v1/charges/' + chId + '?expand[]=balance_transaction');
        Object btObj = ch.get('balance_transaction');
        if (btObj instanceof Map<String, Object>) {
            return (Map<String, Object>) btObj;
        } else if (btObj instanceof String) {
            String btId = (String) btObj;
            return httpGet('/v1/balance_transactions/' + btId);
        }
        return null;
    }
    
    private Totals fetchTotalsByPaymentIntent(String piId) {
        Map<String, Object> pi = httpGet('/v1/payment_intents/' + piId + '?expand[]=charges.data.balance_transaction');
        Map<String, Object> charges = (Map<String, Object>) pi.get('charges');
        if (charges == null) return null;
        return totalsFromChargeCollection((List<Object>) charges.get('data'));
    }
    
    private Totals fetchTotalsByInvoice(String invId) {
        Map<String, Object> invoice = httpGet(
            '/v1/invoices/' + invId +
            '?expand[]=charge.balance_transaction&expand[]=payment_intent.charges.data.balance_transaction'
            );
        if (invoice == null) {
            return null;
        }
        
        Object chargeObj = invoice.get('charge');
        if (chargeObj instanceof Map<String, Object>) {
            Totals fromExpandedCharge = totalsFromBalanceTransaction(
                resolveBalanceTransactionFromCharge((Map<String, Object>) chargeObj)
                );
            if (fromExpandedCharge != null) {
                return fromExpandedCharge;
            }
        }
        
        String chargeId = extractStripeId(chargeObj);
        if (!String.isBlank(chargeId)) {
            Totals fromCharge = totalsFromBalanceTransaction(fetchBalanceTransactionByCharge(chargeId));
            if (fromCharge != null) {
                return fromCharge;
            }
        }
        
        Object paymentIntentObj = invoice.get('payment_intent');
        if (paymentIntentObj instanceof Map<String, Object>) {
            Map<String, Object> pi = (Map<String, Object>) paymentIntentObj;
            Map<String, Object> charges = (Map<String, Object>) pi.get('charges');
            Totals fromExpandedPi = totalsFromChargeCollection(
                charges == null ? null : (List<Object>) charges.get('data')
                );
            if (fromExpandedPi != null) {
                return fromExpandedPi;
            }
        }
        
        String paymentIntentId = extractStripeId(paymentIntentObj);
        if (!String.isBlank(paymentIntentId)) {
            return fetchTotalsByPaymentIntent(paymentIntentId);
        }
        
        Totals fromInvoiceCharges = fetchTotalsFromInvoiceCharges(invId);
        if (fromInvoiceCharges != null) {
            return fromInvoiceCharges;
        }
        
        return null;
    }
    
    private Totals totalsFromChargeCollection(List<Object> data) {
        if (data == null || data.isEmpty()) {
            return null;
        }
        
        Decimal feeTotal = 0;
        Decimal netTotal = 0;
        Boolean hasFee = false;
        Boolean hasNet = false;
        
        for (Object item : data) {
            if (!(item instanceof Map<String, Object>)) {
                continue;
            }
            Map<String, Object> charge = (Map<String, Object>) item;
            Map<String, Object> bt = resolveBalanceTransactionFromCharge(charge);
            if (bt == null) {
                continue;
            }
            Decimal fee = amountFromStripe(bt.get('fee'));
            Decimal net = amountFromStripe(bt.get('net'));
            if (fee != null) {
                feeTotal += fee;
                hasFee = true;
            }
            if (net != null) {
                netTotal += net;
                hasNet = true;
            }
        }
        
        if (!hasFee || !hasNet) {
            return null;
        }
        return new Totals(
            feeTotal.setScale(2, System.RoundingMode.HALF_UP),
        netTotal.setScale(2, System.RoundingMode.HALF_UP)
            );
    }
    
    private Totals fetchTotalsFromInvoiceCharges(String invId) {
        if (String.isBlank(invId)) {
            return null;
        }
        String encoded = EncodingUtil.urlEncode(invId, 'UTF-8');
        Map<String, Object> response = httpGet(
            '/v1/charges?invoice=' + encoded + '&expand[]=data.balance_transaction'
            );
        if (response == null) {
            return null;
        }
        Object dataObj = response.get('data');
        if (!(dataObj instanceof List<Object>)) {
            return null;
        }
        return totalsFromChargeCollection((List<Object>) dataObj);
    }
    
    private Map<String, Object> resolveBalanceTransactionFromCharge(Map<String, Object> charge) {
        if (charge == null) {
            return null;
        }
        Object btObj = charge.get('balance_transaction');
        if (btObj instanceof Map<String, Object>) {
            return (Map<String, Object>) btObj;
        }
        if (btObj instanceof String) {
            return httpGet('/v1/balance_transactions/' + (String) btObj);
        }
        String chargeId = extractStripeId(charge);
        if (!String.isBlank(chargeId)) {
            return fetchBalanceTransactionByCharge(chargeId);
        }
        return null;
    }
    
    private Totals totalsFromBalanceTransaction(Map<String, Object> bt) {
        if (bt == null) {
            return null;
        }
        Decimal fee = amountFromStripe(bt.get('fee'));
        Decimal net = amountFromStripe(bt.get('net'));
        if (fee == null || net == null) {
            return null;
        }
        return new Totals(fee, net);
    }
    
    private String extractStripeId(Object raw) {
        if (raw == null) {
            return null;
        }
        if (raw instanceof String) {
            String str = (String) raw;
            return String.isBlank(str) ? null : str;
        }
        if (raw instanceof Map<String, Object>) {
            Map<String, Object> asMap = (Map<String, Object>) raw;
            Object idObj = asMap.get('id');
            if (idObj instanceof String) {
                String idStr = (String) idObj;
                return String.isBlank(idStr) ? null : idStr;
            }
        }
        return null;
    }
    
    private Map<String, Object> httpGet(String pathAndQuery) {
        HttpRequest req = new HttpRequest();
        req.setMethod('GET');
        req.setEndpoint('callout:' + STRIPE_NAMED_CREDENTIAL + pathAndQuery);
        req.setHeader('Stripe-Version', STRIPE_API_VERSION);
        req.setTimeout(20000);
        
        HTTPResponse res = new Http().send(req);
        Integer code = res.getStatusCode();
        if (code < 200 || code >= 300) {
            // Deja el mensaje para diagnóstico; el retry se maneja arriba
            throw new CalloutException('Stripe ' + code + ': ' + res.getBody());
        }
        return (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
    }
    
    private Decimal amountFromStripe(Object raw) {
        Decimal cents = toDecimal(raw);
        if (cents == null) {
            return null;
        }
        Decimal amount = cents / 100;
        return amount.setScale(2, System.RoundingMode.HALF_UP);
    }
    
    private Decimal toDecimal(Object raw) {
        if (raw == null) {
            return null;
        }
        if (raw instanceof Decimal) {
            return (Decimal) raw;
        }
        try {
            return Decimal.valueOf(String.valueOf(raw));
        } catch (Exception e) {
            throw new CalloutException('Formato numérico no soportado desde Stripe: ' + raw);
        }
    }
}