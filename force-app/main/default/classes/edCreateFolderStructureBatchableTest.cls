/* **************************************************************************
* Copyright © 2015-2022, Neilon Technologies LLP
* All rights reserved
*
* Controller Class: edCreateFolderStructureBatchableTest
* Created by Suresh Meghnathi: 13/06/2022
*
* - Test class for edCreateFolderStructureBatchable.

* - Modifications:
* - Suresh Meghnathi, 13/06/2022 – Initial Development
************************************************************************** */
@isTest
public class edCreateFolderStructureBatchableTest {
	@testsetup static void createTestData(){
        // Create buckets
        NEILON__Folder__c bucket = S3LinkTestUtils.createFoldersForBucket('Test_Bucket1');
    }
    
    static testMethod void testCreateFolderStructure() {
        // Create account
        S3LinkAccountTriggerHandler.isSkipTrigger = true;
        Account account = S3LinkTestUtils.createAccount();
        S3LinkAccountTriggerHandler.isSkipTrigger = false;
        
        // Start batch
		Test.startTest();
        edCreateFolderStructureBatchable batchable = new edCreateFolderStructureBatchable('Select Id From Account');
        Database.executeBatch(batchable, 1);
        Test.stopTest();
        
		// Get record home folders
        List<NEILON__Folder__c> recordHomeFolders = [Select Id From NEILON__Folder__c Where NEILON__Record_Home__c = true AND NEILON__Parent_Id__c =: account.Id];
        system.assertEquals(1, recordHomeFolders.size());
    }
}