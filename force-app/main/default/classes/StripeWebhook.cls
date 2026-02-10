@RestResource(urlMapping='/StripeWebhook')
global with sharing class StripeWebhook {
    @HttpPost
    global static void handle() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;

        if (req == null || req.requestBody == null) {
            if (res != null) res.statusCode = 400;
            return;
        }

        String rawPayload = req.requestBody.toString();

        try {
            validateSignature(req, rawPayload);
        } catch (SignatureValidationException sve) {
            System.debug(LoggingLevel.ERROR, 'StripeWebhook signature validation failed: ' + sve.getMessage());
            if (res != null) {
                res.statusCode = 400;
                res.responseBody = Blob.valueOf('Invalid signature');
            }
            return;
        }

        Id jobId = StripeWebhookProcessor.enqueue(rawPayload);
        System.debug(LoggingLevel.INFO, 'Stripe webhook payload enqueued jobId=' + jobId);

        if (res != null) {
            res.statusCode = 200;
        }
    }

    private static void validateSignature(RestRequest req, String payload) {
        String sigHeader = req.headers != null ? req.headers.get(STRIPE_SIGNATURE_HEADER) : null;
        if (String.isBlank(sigHeader)) {
            throw new SignatureValidationException('Missing Stripe-Signature header');
        }

        Map<String, String> attributes = parseSignatureHeader(sigHeader);

        String timestampStr = attributes.get('t');
        String providedSignature = attributes.get('v1');
        if (String.isBlank(timestampStr) || String.isBlank(providedSignature)) {
            throw new SignatureValidationException('Incomplete Stripe signature header');
        }

        Long timestamp;
        try {
            timestamp = Long.valueOf(timestampStr);
        } catch (Exception ex) {
            throw new SignatureValidationException('Invalid Stripe signature timestamp: ' + ex.getMessage());
        }

        Long nowSeconds = Datetime.now().getTime() / 1000;
        if (Math.abs(nowSeconds - timestamp) > SIGNATURE_TOLERANCE_SECONDS) {
            throw new SignatureValidationException('Stripe signature timestamp outside tolerance');
        }

        String expectedSignature = computeSignature(timestamp, payload);
        if (!constantTimeEquals(expectedSignature, providedSignature)) {
            throw new SignatureValidationException('Stripe signature mismatch');
        }
    }

    private static Map<String, String> parseSignatureHeader(String header) {
        Map<String, String> result = new Map<String, String>();
        for (String token : header.split(',')) {
            List<String> pair = token.split('=');
            if (pair.size() == 2) {
                result.put(pair[0].trim(), pair[1].trim());
            }
        }
        return result;
    }

    private static String computeSignature(Long timestamp, String payload) {
        Blob keyBlob = Blob.valueOf(getSigningSecret());
        Blob payloadBlob = concatForMac(timestamp, payload);
        Blob mac = StripeSignatureUtil.computeHmacSha256(keyBlob, payloadBlob);
        return EncodingUtil.convertToHex(mac);
    }

    private static Blob concatForMac(Long timestamp, String payload) {
        Blob timestampBlob = Blob.valueOf(String.valueOf(timestamp));
        Blob dotBlob = Blob.valueOf('.');
        Blob payloadBlob = payload != null ? Blob.valueOf(payload) : Blob.valueOf('');
        return EncodingUtil.convertFromHex(
            EncodingUtil.convertToHex(timestampBlob) +
            EncodingUtil.convertToHex(dotBlob) +
            EncodingUtil.convertToHex(payloadBlob)
        );
    }

    private static Boolean constantTimeEquals(String a, String b) {
        if (a == null || b == null) return false;
        Integer min = Math.min(a.length(), b.length());
        Integer diff = a.length() ^ b.length();
        for (Integer i = 0; i < min; i++) {
            diff |= a.charAt(i) ^ b.charAt(i);
        }
        return diff == 0;
    }

    private static final String STRIPE_SIGNATURE_HEADER = 'Stripe-Signature';
    private static final Long SIGNATURE_TOLERANCE_SECONDS = 300;

    private class SignatureValidationException extends Exception {}

    @TestVisible private static String signingSecretOverride;
    @TestVisible static void setSigningSecretForTest(String secret) {
        signingSecretOverride = secret;
    }

    private static String getSigningSecret() {
        if (String.isNotBlank(signingSecretOverride)) {
            return signingSecretOverride;
        }

        String developerName = resolveSettingsDeveloperName();
        StripeSettings__mdt settings = StripeSettings__mdt.getInstance(developerName);
        if (settings == null) {
            throw new SignatureValidationException('Stripe signing secret metadata missing for ' + developerName);
        }

        if (String.isBlank(settings.WebhookSigningSecret__c)) {
            throw new SignatureValidationException('Stripe signing secret metadata empty for ' + developerName);
        }

        return settings.WebhookSigningSecret__c;
    }

    @TestVisible
    private static String resolveSettingsDeveloperName() {
        return Util.IsCurrentEnvironmentSandbox ? 'Sandbox' : 'Production';
    }
}