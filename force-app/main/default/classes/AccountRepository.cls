public with sharing class AccountRepository {
	
	public static Map<Id, Account> getAccountIdByAccountByIds(Set<Id> accountIds) {
		Map<Id, Account> result = new Map<Id, Account>();
		try {
			Map<Id, Account> query  = new Map<Id, Account>(
				[
					SELECT Id, ContactID__c
					FROM Account
					WHERE Id IN: accountIds
				]
			);
			result.putAll(query);
		} catch(Exception e) {
		}
		return result;		
	}
    //Ankit 03-16-2021 Changes do for Account tab Add "Valorar" button related.
    public static List<Account> getAccountById(Id accountId){
        List<Account> accounts = new List<Account>();
		if (String.isBlank(accountId)) {
			return accounts;
		}
		try {
			List<Account> query = [
	            SELECT Id, OwnerId
	            FROM Account 
	            WHERE Id =: accountId 
	            LIMIT 1
	        ];
	        accounts.addAll(query);
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
		return accounts;
    }
}