public class Randomizer {

    private static final List<String> LOWER_CASE_CHARACTERS = new List<String> {
        'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm', 'n', 'o', 
        'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z'
    };
    private static final List<String> UPPER_CASE_CHARACTERS = new List<String> {
        'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N', 'O', 
        'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z'
    };

    private static final Integer MIN_PASSWORD_LENGTH = 3;
    private static final String MIN_PASSWORD_ERROR_MESSAGE = 'The minimum length must be: ' + MIN_PASSWORD_LENGTH;
    private static final String MIN_CODE_ERROR_MESSAGE = 'The code length must be greather than 0';

    public static Integer getRandomIntegerBetween(Integer minValue, Integer maxValue) {
        return minValue + (Integer)(Math.random() * ((maxValue - minValue) + 1));
    }

    public static Integer getRandomInteger(Integer maxValue) {
        return getRandomIntegerBetween(0, maxValue);
    }

    public static String generateComplexPassword(Integer passwordLength) {
        if (passwordLength < MIN_PASSWORD_LENGTH) {
            throw new RandomizerException(MIN_PASSWORD_ERROR_MESSAGE);
        }
        String password = getRandomLowercaseCharacter() + getRandomUpperCaseCharacter() + getSingleCharacterIntegerAsString();
        return generateRandomCode(passwordLength, password);
    }

    private static String generateRandomCode(Integer codeLength, String code) {
        Integer randomIndex;
        while(code.length() < codeLength) {
            randomIndex = getRandomInteger(2);
            if (randomIndex == 0) {
                code += getRandomLowerCaseCharacter();
            } else if (randomIndex == 1) {
                code += getRandomUpperCaseCharacter();
            } else {
                code += getSingleCharacterIntegerAsString();
            }
        }
        return code;
    }

    public static String getRandomCode(Integer codeLength) {
        if (codeLength <= 0) {
            throw new RandomizerException(MIN_CODE_ERROR_MESSAGE);
        }
        String randomCode = '';
        return generateRandomCode(codeLength, randomCode);
    }

    private static String getRandomLowerCaseCharacter() {
        return LOWER_CASE_CHARACTERS.get(getRandomInteger(LOWER_CASE_CHARACTERS.size() - 1));
    }

    private static String getRandomUpperCaseCharacter() {
        return UPPER_CASE_CHARACTERS.get(getRandomInteger(UPPER_CASE_CHARACTERS.size() - 1));
    }

    private static String getSingleCharacterIntegerAsString() {
        return String.valueOf(getRandomInteger(9));
    }

    public class RandomizerException extends Exception {}
}