public without sharing class AccountService {
    private static AccountSelector accountSelector = new AccountSelector();

    public interface AccountServiceInterface {
        Map<String, Object> findDuplicatesByEmail(String email);
        Map<String, Object> findDuplicatesByPhone(String phone);
        Map<String, Object> findDuplicatesByDNI(String dni);
        Account getFieldsAccountById(String accountId);
        Map<String, Object> updateFields(Account newAccount);
    }
    public without sharing class AccountServiceImpl implements AccountServiceInterface {
        
        public Map<String, Object> findDuplicatesByEmail(String email) {
            Map<String, Object> resultMap = new Map<String, Object>();
        
            List<Account> lstAccount = accountSelector.selectByEmail(new Set<String>{ email });
            Map<Id, Account> accountMap = new Map<Id, Account>(lstAccount);
        
            resultMap.put('accounts', accountMap);
            resultMap.put('found', !accountMap.isEmpty());
        
            return resultMap;
        }        
    
        public Map<String, Object> findDuplicatesByPhone(String phone) {            
            Map<String, Object> resultMap = new Map<String, Object>();
        
            if (String.isBlank(phone)) {
                resultMap.put('accounts', new Map<Id, Account>());
                resultMap.put('found', false);
                return resultMap;
            }
    
            List<List<SObject>> soslResults = accountSelector.selectByPhone(phone);
            List<Account> lstAccount = (List<Account>) soslResults[0];
            Map<Id, Account> accountMap = new Map<Id, Account>(lstAccount);
    
            resultMap.put('accounts', accountMap);
            resultMap.put('found', !accountMap.isEmpty());

            return resultMap;
        }

        public Map<String, Object> findDuplicatesByDNI(String dni) {            
            Map<String, Object> resultMap = new Map<String, Object>();
        
            if (String.isBlank(dni)) {
                resultMap.put('accounts', new Map<Id, Account>());
                resultMap.put('found', false);
                return resultMap;
            }
    
            List<Account> lstAccount = accountSelector.selectByDni(new Set<String>{ dni });
            Map<Id, Account> accountMap = new Map<Id, Account>(lstAccount);
    
            resultMap.put('accounts', accountMap);
            resultMap.put('found', !accountMap.isEmpty());

            return resultMap;
        }

        public Account getFieldsAccountById(String accountId) {
            Account account = [SELECT Id,FirstName,LastName,DNI__pc,PersonEmail,Phone,PersonContactId,tempKey__c,tempPass__c FROM Account WHERE Id =: accountId LIMIT 1];
            return account;
        } 

        public Map<String, Object> updateFields(Account newAccount) {  
            Map<String, Object> result = new Map<String, Object>();
            
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ Account.sObjectType});
            
            try {
                uow.registerDirty(newAccount);
                uow.commitWork();
                result.put('success', true);
                result.put('accountId', newAccount.Id);
            } catch(Exception e) {
                result.put('success', false);
                result.put('error', e.getMessage());
            }
            return result;
        }
    }

    private static final String OTHER = 'Other';

    public static Boolean isAccount(Id parentId) {
        return getObjectNameFromId(parentId).equalsIgnoreCase(Quip.ACCOUNT_TYPE);
    }

    public static String getObjectNameFromId(Id recordId) {
        return recordId.getSObjectType().getDescribe().getName();
    }

    public static String getDisplayName(String field, String documentName, String userProvidedName) {
        String displayName;
        if (!field.equalsIgnoreCase(OTHER)) {
            displayName = Account.SObjectType.getDescribe().fields.getMap().get(field).getDescribe().getLabel();
        } else {
            displayName = String.isBlank(userProvidedName) ? documentName : userProvidedName;
        }
        return displayName;
    }

    public static void updateRecord(Id parentId, String field) {
        Account record = (Account) SObjectRepository.getRecordAllFields(parentId, getObjectNameFromId(parentId));
        Boolean checkbox = (Boolean) record.get(field);
        if (!checkbox) {
            record.put(field, true);
            update record;
        }
    }

    public static void updateAccountCheckbox(Id documentId, String name, Id recordId) {
        Account record;
        try {
            record = (Account) SObjectRepository.getRecordAllFields(recordId, getObjectNameFromId(recordId));
        } catch (Exception e) {
        }
        if (record.Id != null && !name.equalsIgnoreCase(OTHER)) {
            record.put(name, false);
            update record;
        }
    }

    public static void setPhonePrefix(List<Account> accounts) {
        for (Account a : accounts) {
            if (String.isNotBlank(a.Phone)) {
                if (Pattern.compile('^\\+\\s*34').matcher(a.Phone).find()) {
                    a.Phone = a.Phone.normalizeSpace();
                } else {
                    a.Phone = '+34' + a.Phone.normalizeSpace();
                }
            }
        }
    }

    public static String getDepartment(String province) {
        if (String.isEmpty(province)) {
            return '1 - Barcelona';
        }

        List<String> resto = new List<String>{
            '15',
            '01',
            '02',
            '03',
            '04',
            '33',
            '06',
            '09',
            '10',
            '11',
            '39',
            '51',
            '14',
            '18',
            '20',
            '21',
            '22',
            '07',
            '23',
            '26',
            '35',
            '27',
            '29',
            '52',
            '30',
            '31',
            '32',
            '36',
            '37',
            '38',
            '41',
            '42',
            '44',
            '46',
            '48',
            '49'
        };

        List<String> madrid = new List<String>{ '05', '13', '16', '19', '24', '28', '34', '40', '45', '47' };

        List<String> barcelona = new List<String>{ '08', '12', '17', '25', '43', '50' };

        if (barcelona.contains(province)) {
            return '1 - Barcelona';
        }

        if (madrid.contains(province)) {
            return '2 - Madrid';
        }

        if (resto.contains(province)) {
            return '3 - Resto de España';
        }

        return '1 - Barcelona';
    }

    public static void setOwner(Set<Id> accountIds) {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(new List<Schema.SObjectType>{ Account.SObjectType });

        for (Account a : [
            SELECT Id, RoundRobinAccount__c, OwnerId
            FROM Account
            WHERE Id IN :accountIds
        ]) {
            if (RoundRobinService.assignmentMap.containsKey(Integer.valueOf(a.RoundRobinAccount__c))) {
                Id ownerId = RoundRobinService.assignmentMap.get(Integer.valueOf(a.RoundRobinAccount__c)).Id;

                if (a.OwnerId != ownerId) {
                    uow.registerDirty(new Account(Id = a.Id, OwnerId = ownerId));
                }
            }
        }

        uow.commitWork();
    }

    public static void setNotesCharCount(List<Account> accounts) {
        for (Account a : accounts) {
            a.NotesCharCount__c = String.isBlank(a.Notas__pc) ? 0 : a.Notas__pc.length();
        }
    }
}