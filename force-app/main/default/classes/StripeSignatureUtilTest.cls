@IsTest
private class StripeSignatureUtilTest {

    @IsTest
    static void testMatchesStandardHmac() {
        StripeSignatureUtil.setForceFallback(false);
        String secret  = 'test_secret';
        String payload = 'payload_sample';

        Blob expected = Crypto.generateMac('HmacSHA256', Blob.valueOf(payload), Blob.valueOf(secret));
        Blob actual   = StripeSignatureUtil.computeHmacSha256(Blob.valueOf(secret), Blob.valueOf(payload));

        System.assertEquals(EncodingUtil.convertToHex(expected), EncodingUtil.convertToHex(actual),
            'La implementación debe coincidir con el HMAC estándar para payloads pequeños');
    }

    @IsTest
    static void testHandlesLargePayload() {
        String secret = 'test_secret';

        String payload = '';
        for (Integer i = 0; i < 6000; i++) {
            payload += 'X';
        }

        StripeSignatureUtil.setForceFallback(false);
        Blob result = StripeSignatureUtil.computeHmacSha256(Blob.valueOf(secret), Blob.valueOf(payload));

        System.assertNotEquals(null, result, 'Debe devolver un blob para payloads grandes');
        System.assertEquals(32, result.size(), 'HMAC-SHA256 siempre produce 32 bytes');
    }

    @IsTest
    static void testHandlesLongSecret() {
        StripeSignatureUtil.setForceFallback(true);

        String longSecret = '';
        for (Integer i = 0; i < 200; i++) {
            longSecret += 'key';
        }

        String payload = 'short payload';

        Blob expected = Crypto.generateMac('HmacSHA256', Blob.valueOf(payload), Blob.valueOf(longSecret));
        Blob actual   = StripeSignatureUtil.computeHmacSha256(Blob.valueOf(longSecret), Blob.valueOf(payload));

        System.assertEquals(EncodingUtil.convertToHex(expected), EncodingUtil.convertToHex(actual),
            'Debe soportar claves mayores al bloque de SHA-256');

        StripeSignatureUtil.setForceFallback(false);
    }
}