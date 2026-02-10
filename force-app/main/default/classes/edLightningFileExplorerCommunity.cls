/* **************************************************************************
* Copyright © 2015-2022, Neilon Technologies LLP.
* All rights reserved
*
* Controller Class: edLightningFileExplorerCommunity
* Created by Suresh Meghnathi, 11/06/2022
*
* This is the conroller for custom S3 file upload.

* - Modifications:
* - Suresh Meghnathi, 11/06/2022 – Initial Development
************************************************************************** */
public class edLightningFileExplorerCommunity {
	/**************************************************************************
       Purpose: This method is used to get the folder
       Returns: 
       Throws [Exceptions]: 
    ****************************************************************************/
   	@AuraEnabled
    public static String getFolder(){
        return edLightningFileExplorerCommunity.getRecordHomeFolder();
    }
    
    public static String getRecordHomeFolder(){
		try{
			// Folder id
            String folderId;
            // Account id
            Id accountId;
            
            // Get user
            if(!Test.isRunningTest()){
            	List<User> users = [Select Id, AccountId From User Where Id = :UserInfo.getUserId() LIMIT 1];
            	if(!users.isEmpty()){
            		accountId  = users[0].AccountId;
            	}
            } else{
            	accountId = [Select Id From Account Where Name = 'Test Account' LIMIT 1].Id;
            }
            
            // Create folder structure for account
			if(accountId != null){
                NEILON__Folder__c accontFolder = NEILON.apGLobalUtils.buildFolderArchitecture(accountId);
                if(accontFolder != null){
                    folderId = accontFolder.Id;
                }
            } else{
                throw new apApplicationException(System.Label.Non_Community_User_Error_Message);
            }
            
            // Check root folder
            if(String.isBlank(folderId)){
                throw new apApplicationException(System.Label.Account_Not_Found_For_Community_User_Error_Message);
            }
            
            // Return folder
            return accountId;
		} catch(Exception ex){
            // Throw error
            throw new AuraHandledException(ex.getMessage());
        }
    }
    
    /*
    Exception Info
    */
    public class apApplicationException extends Exception{
    }
}