public without sharing class CipDatosPersonalesController {
    private static AccountService.AccountServiceInterface accountService = new AccountService.AccountServiceImpl();
    
    
    @AuraEnabled
    public static Map<String, Object> findDuplicateEmail(String email){
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            Map<String, Object> accountResult = accountService.findDuplicatesByEmail(email);
            Map<Id, Account> accountMap = (Map<Id, Account>) accountResult.get('accounts');
            if (accountMap != null && !accountMap.isEmpty()) {
                Set<Id> accountIds = accountMap.keySet();
                List<Opportunity> oppList = [
                    SELECT Id, AccountId, Name, StageName, Valoration__c
                    FROM Opportunity
                    WHERE AccountId IN :accountIds
                    AND StageName NOT IN ('Closed Lost', 'Closed Won')
                    AND Type = 'IP'
                ];
                
                for (Opportunity opp : oppList) {
                    if (opp.Valoration__c != null) {
                        result.put('valorationId', opp.Valoration__c);
                        result.put('found', true);
                        return result;
                    }
                }
                
                Account oldestAccount;
                for (Account acc : accountMap.values()) {
                    if (oldestAccount == null || acc.CreatedDate < oldestAccount.CreatedDate) {
                        oldestAccount = acc;
                    }
                }
                if (oldestAccount != null) {
                    result.put('accountId', oldestAccount.Id);
                    result.put('found', true);
                } else {
                    result.put('found', false);
                    return result;
                }
            } else {
                result.put('found', false);
                return result;
            }
            
            return result;
            
        } catch (Exception e) {
            System.debug('Error en findDuplicateEmail: ' + e.getMessage());
            result.put('found', false);
            result.put('error', e.getMessage());
            return result;
        }
    }
}