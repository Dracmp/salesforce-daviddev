public with sharing class StringService {
    @AuraEnabled(cacheable=true)
    public static String properCase(String input) {
        if (String.isBlank(input)) {
            return null;
        }

        List<String> words = input.normalizeSpace().toLowerCase().split(' ');

        for (Integer i = 0; i < words.size(); i++) {
            words[i] = words[i].capitalize();
        }

        return String.join(words, ' ');
    }
}