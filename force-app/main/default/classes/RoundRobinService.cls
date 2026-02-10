public without sharing class RoundRobinService {
    final public static Map<Integer, User> assignmentMap = new Map<Integer, User>();
    final public static System.Domain domainInfo = System.DomainParser.parse(URL.getOrgDomainUrl());

    static {
        List<RoundRobinSetting__mdt> settings = RoundRobinSetting__mdt.getAll().values();
        String suffix = domainInfo.getSandboxName();
        System.debug(suffix);
        Set<String> usernames = new Set<String>();

        for (RoundRobinSetting__mdt s : settings) {
            String username =  String.isBlank(suffix) ? s.Username__c : s.Username__c + '.' + suffix;
            usernames.add(username);
        }

        Map<String, User> users = new Map<String, User>();

        for (User u : [
            SELECT Id, Username, Phone, Name, Title, FirstName
            FROM User
            WHERE Username IN :usernames AND IsActive = true
        ]) {
            users.put(u.Username, u);
        }

        for (RoundRobinSetting__mdt s : settings) {
            String username =  String.isBlank(suffix) ? s.Username__c : s.Username__c + '.' + suffix;
            if (users.containsKey(username)) {
                assignmentMap.put(Integer.valueOf(s.Orden__c), users.get(username));
            }
        }
    }
}