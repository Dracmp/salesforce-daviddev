/* **************************************************************************
* Copyright © 2015-2022, Neilon Technologies LLP.
* All rights reserved
*
* Controller Class: S3LinkAccountTriggerHandler
* Created by Suresh Meghnathi: 11/06/2022
*
* -Trigger Handler class for account trigger
*
* - Modifications:
* - Suresh Meghnathi, 11/06/2022 – Initial Development
************************************************************************** */
public without sharing class S3LinkAccountTriggerHandler {
	// Flag to skip trigger
    public static Boolean isSkipTrigger = false;
    
    /*
    *   Executed:   On after insert of accounts
    *   Purpose:    Create folder structure
    *   Parameters: 
    *   UnitTests:  
    */
    public void onAfterInsert(List<Account> newAccounts){
        if(!isSkipTrigger){
            // List of account ids
            Set<Id> accountIds = new Set<Id>();
            for(Account newAccount : newAccounts){
                if(newAccount.Id != null){
                    accountIds.add(newAccount.Id);
                }
            }
            
            // Create folder structure
            if(!accountIds.isEmpty()){
            	try{
                	NEILON.apGlobalUtils.buildFolderArchitecture(accountIds);
            	} catch(Exception e){
            	}
            }
        }
    }
}