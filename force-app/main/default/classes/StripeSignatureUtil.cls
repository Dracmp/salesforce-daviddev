public without sharing class StripeSignatureUtil {

    public static Blob computeHmacSha256(Blob secret, Blob message) {
        if (secret == null || message == null) {
            return null;
        }

        if (!forceFallbackForTest) {
            try {
                return Crypto.generateMac('HmacSHA256', message, secret);
            } catch (System.SecurityException se) {
                if (se == null || se.getMessage() == null || !se.getMessage().contains('size less than 4k')) {
                    throw se;
                }
            }
        }

        return computeFallback(secret, message);
    }

    private static Blob computeFallback(Blob secret, Blob message) {
        String keyHex = EncodingUtil.convertToHex(secret);
        Integer blockBytes = 64; 

        // Clave > bloque → hash SHA-256
        if ((keyHex.length() / 2) > blockBytes) {
            keyHex = EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256', secret));
        }
        // Clave < bloque → pad con 0s
        while ((keyHex.length() / 2) < blockBytes) {
            keyHex += '00';
        }

        // 0x36=54, 0x5c=92
        String ipadHex = xorHex(keyHex, 54);
        String opadHex = xorHex(keyHex, 92);

        String messageHex = EncodingUtil.convertToHex(message);

        // inner = SHA256( (key ^ ipad) || message )
        Blob innerHash = Crypto.generateDigest('SHA-256', EncodingUtil.convertFromHex(ipadHex + messageHex));
        String innerHex = EncodingUtil.convertToHex(innerHash);

        // final = SHA256( (key ^ opad) || inner )
        Blob finalHash = Crypto.generateDigest('SHA-256', EncodingUtil.convertFromHex(opadHex + innerHex));
        return finalHash;
    }

    private static String xorHex(String hex, Integer xorByte) {
        String result = '';
        for (Integer i = 0; i < hex.length(); i += 2) {
            Integer value = parseHexByte(hex.substring(i, i + 2));
            Integer xorVal = (value ^ xorByte);

            // Normalizar a 0..255 SIN usar el operador '%'
            while (xorVal < 0)  xorVal += 256;
            while (xorVal >= 256) xorVal -= 256;

            result += toHexByte(xorVal);
        }
        return result;
    }

    private static Integer parseHexByte(String pair) {
        String digits = '0123456789abcdef';
        String normalized = pair.toLowerCase();
        Integer hi = digits.indexOf(normalized.substring(0, 1));
        Integer lo = digits.indexOf(normalized.substring(1, 2));
        return hi * 16 + lo;
    }

    private static String toHexByte(Integer value) {
        Integer normalized = value;
        while (normalized < 0) normalized += 256;
        while (normalized >= 256) normalized -= 256;
        String digits = '0123456789abcdef';
        Integer hi = normalized / 16;
        Integer lo = normalized - (hi * 16);
        return digits.substring(hi, hi + 1) + digits.substring(lo, lo + 1);
    }

    private static Boolean forceFallbackForTest = false;
    public static void setForceFallback(Boolean value) {
        forceFallbackForTest = (value == null) ? false : value;
    }
}