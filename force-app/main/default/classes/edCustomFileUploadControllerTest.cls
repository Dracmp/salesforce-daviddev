/* **************************************************************************
* Copyright © 2015-2022, Neilon Technologies LLP
* All rights reserved
*
* Controller Class: edCustomFileUploadControllerTest
* Created by Suresh Meghnathi: 18/06/2022
*
* - Test class for edCustomFileUploadController.

* - Modifications:
* - Suresh Meghnathi, 18/06/2022 – Initial Development
************************************************************************** */
@isTest
public class edCustomFileUploadControllerTest {
	@testsetup static void createTestData(){
        // Create buckets
        NEILON__Folder__c bucket = S3LinkTestUtils.createFoldersForBucket('Test_Bucket1');
    }
    
    static testMethod void testGetFolder() {
        // Create account
        Account account = S3LinkTestUtils.createAccount();
        
        // Create folder
        String accountId = edCustomFileUploadController.getFolder();
		
		// Get record home folders
        List<NEILON__Folder__c> recordHomeFolders = [Select Id From NEILON__Folder__c Where NEILON__Record_Home__c = true AND NEILON__Parent_Id__c =: accountId];
        system.assertEquals(1, recordHomeFolders.size());
    }
}