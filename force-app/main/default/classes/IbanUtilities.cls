public class IbanUtilities {
    private static Map<String, String> CHAR_CODES = 
        new Map <String, String>();

    static {
        String alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
        Integer value = 10;

        for (String c : alphabet.split('')) {
            CHAR_CODES.put(c, String.valueOf(value));
            value++;
        }
    }

    @AuraEnabled
    public static ValidationResult isValid(String iban) {
        if (!isLengthValid(format(iban))) {
            return new ValidationResult(
                false,
                'La longitud del IBAN es incorrecto, debe introducir 24 caracteres.'
            );
        }

        if (!isModValid(format(iban))) {
            return new ValidationResult(
                false,
                'El IBAN proporcionado no es válido.'
            );
        }

        return new ValidationResult(
            true, null
        );
    }

    public static String format(String iban) {
        if (String.isBlank(iban)) {
            return null;
        }

        String result = iban.replaceAll('(\\s+)', '');
        return result.toUpperCase();
    }

    public static Boolean isLengthValid(String iban) {
        if (String.isBlank(iban)) {
            return false;
        }

        return iban.length() == 24;
    }

    public static Boolean isModValid(String iban) {
        String newIban = iban.right(iban.length() - 4) + iban.left(4);

        for (String c : CHAR_CODES.keySet()) {
            newIban = newIban.replaceAll(c, String.valueOf(CHAR_CODES.get(c)));
        }

        return mod97(newIban) == 1 ? true : false;
    }

    public static Integer mod97(String intNumber) {
        while (intNumber.length() > 9) {
            String partialMod = String.valueOf(Math.mod(
                Integer.valueOf(intNumber.left(9)),
                97
            ));

            intNumber = partialMod + intNumber.right(intNumber.length() - 9);
        }

        return Math.mod(Integer.valueOf(intNumber), 97);
    }

    public class ValidationResult {
        @AuraEnabled public Boolean isValid;
        @AuraEnabled public String errorMessage;

        ValidationResult(Boolean isValid, String message) {
            this.isValid = isValid;
            this.errorMessage = message;
        }
    }
}