/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             :
 * @last modified on  : 09-20-2023
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
 **/
public without sharing class PremiumLawyerRoundRobinService {
    final public static Map<Integer, User> assignmentMap = new Map<Integer, User>();
    final public static System.Domain domainInfo = System.DomainParser.parse(URL.getOrgDomainUrl());

    static {
        List<PremiumLawyerAssigment__mdt> settings = PremiumLawyerAssigment__mdt.getAll().values();
        String suffix = domainInfo.getSandboxName();
        System.debug(suffix);
        Set<String> usernames = new Set<String>();

        for (PremiumLawyerAssigment__mdt s : settings) {
            String username = String.isBlank(suffix) ? s.Username__c : s.Username__c + '.' + suffix;
            usernames.add(username);
        }

        Map<String, User> users = new Map<String, User>();

        for (User u : [
            SELECT Id, Username, Phone, Name, Title, FirstName
            FROM User
            WHERE Username IN :usernames AND IsActive = TRUE
        ]) {
            users.put(u.Username, u);
        }

        for (PremiumLawyerAssigment__mdt s : settings) {
            String username = String.isBlank(suffix) ? s.Username__c : s.Username__c + '.' + suffix;
            if (users.containsKey(username)) {
                assignmentMap.put(Integer.valueOf(s.Orden__c), users.get(username));
            }
        }
    }

    @InvocableMethod(label='Get Account Premium Lawyer')
    public static List<User> getPremiumLawyer(List<Id> accountIds) {
        List<Id> lawyerIds = new List<Id>();
        List<User> lawyers = new List<User>();

        List<Account> accounts = new List<Account>(
            [
                SELECT Id, Round_Robin_Autonumber__pc, PersonContact.Customer_Persona__c
                FROM Account
                WHERE Id IN :accountIds
            ]
        );

        for (Account a : accounts) {
            Integer index = 0;
            Integer roundRobinIndex = a.Round_Robin_Autonumber__pc == null
                ? 0
                : Math.mod(Integer.valueOf(a.Round_Robin_Autonumber__pc), 4);

                // Determinar el tipo de cuenta basado en el campo Customer_Persona__c del primer contacto filtrado
                String personaType =  a.PersonContact.Customer_Persona__c; 

                // Verificar que personaType no sea null antes de proceder
                if (personaType != null) {
                    if (personaType == 'A - IP baja médica' || personaType == 'B - IP otros') {
                        // Cuentas tipo A y B
                        if (roundRobinIndex == 0 || roundRobinIndex == 1) {
                            index = roundRobinIndex;  // 1 de cada 4 va a PL0 o PL1
                        } else {
                            index = roundRobinIndex + 1;  // 3 de cada 4 va a PL2 o PL3
                        }
                    } else if (personaType == 'C - Pensionista' || personaType == 'D - Otros') {
                        // Cuentas tipo C y D
                        if (roundRobinIndex == 0 || roundRobinIndex == 1) {
                            index = roundRobinIndex + 1;  // 3 de cada 4 va a PL1 o PL2
                        } else {
                            index = roundRobinIndex - 1;  // 1 de cada 4 va a PL2 o PL3
                        }
                    }
                } else {
                    // En caso de que el campo Customer_Persona__c sea nulo
                    // Se asigna un abogado por defecto (podrías manejar esto de manera especial)
                    index = 0;
                }

            a.PremiumId__pc = assignmentMap.containsKey(index)
                ? assignmentMap.get(index).Id
                : assignmentMap.get(0).Id;

            lawyerIds.add(a.PremiumId__pc);
        }

        update accounts;

        Map<Id, User> users = new Map<Id, User>(
            [
                SELECT Id, Name
                FROM User
                WHERE Id IN :lawyerIds
            ]
        );

        for (Account a : accounts) {
            lawyers.add(users.get(a.PremiumId__pc));
        }

        return lawyers;
    }
}