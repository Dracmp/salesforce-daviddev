/* **************************************************************************
* Copyright © 2015-2022, Neilon Technologies LLP
* All rights reserved
*
* Controller Class: S3LinkAccountTriggerHandlerTest
* Created by Anil Meghnathi: 18/06/2022
*
* - Test class for S3LinkAccountTriggerHandler.

* - Modifications:
* - Anil Meghnathi, 18/06/2022 – Initial Development
************************************************************************** */
@isTest
public class S3LinkAccountTriggerHandlerTest {
	@testsetup static void createTestData(){
        // Create buckets
        NEILON__Folder__c bucket = S3LinkTestUtils.createFoldersForBucket('Test_Bucket1');
    }
    
    static testMethod void testCreateFolderStructure() {
        // Create account
        Account account = S3LinkTestUtils.createAccount();
        
		// Get record home folders
        List<NEILON__Folder__c> recordHomeFolders = [Select Id From NEILON__Folder__c Where NEILON__Record_Home__c = true AND NEILON__Parent_Id__c =: account.Id];
        system.assertEquals(1, recordHomeFolders.size());
    }
}