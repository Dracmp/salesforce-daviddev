/* **************************************************************************
* Copyright © 2015-2020, Neilon Technologies LLP
* All rights reserved
*
* Controller Class: edManageSalesforceFilesBatchableTest
* Created by Suresh Meghnathi: 01/02/2021
*
* - Test class for edManageSalesforceFilesBatchable.

* - Modifications:
* - Suresh Meghnathi, 01/02/2021 – Initial Development
************************************************************************** */
@isTest
public class edManageSalesforceFilesBatchableTest {
	@testsetup static void createTestData(){
        // Create buckets
        NEILON__Folder__c bucket = s3LinkTestUtils.createFoldersForBucket('Test_Bucket1');
    }
    
    static testMethod void testDeleteMigragedFiles() {
        // Create account
        Account account = s3LinkTestUtils.createAccount();
        
        // Create content document link
        ContentDocumentLink contentDocumentLink = s3LinkTestUtils.createContentDocumentLink('TestTitle', account.Id);
        
        // Create folder strcuture
        edCreateFolderStructureBatchable.createFolderStructure(new Set<Id> {account.Id});
        
        // Migrate files
        edSalesforceFilesMigrationBatchable.migrateSalesforceFiles(account.Id);
    	
        // Get content document 
        ContentDocument contentDocument = [SELECT Id FROM ContentDocument Limit 1];
        
    	// Delete files
        Test.startTest();
        edManageSalesforceFilesBatchable batchable = new edManageSalesforceFilesBatchable('Select Id From Account Where Id = \'' + account.Id + '\'');
        Database.executeBatch(batchable, 1);
        Test.stopTest();
        
        // Check documents
        List<ContentDocument> contentDocuments = [Select Id From contentDocument Where Id = :contentDocument.Id];
        System.assertEquals(0, contentDocuments.size());
    }
}