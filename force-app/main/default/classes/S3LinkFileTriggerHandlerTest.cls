/* **************************************************************************
* Copyright © 2015-2022, Neilon Technologies LLP
* All rights reserved
*
* Controller Class: S3LinkFileTriggerHandlerTest
* Created by Suresh Meghnathi: 13/06/2022
*
* - Test class for S3LinkFileTriggerHandler.

* - Modifications:
* - Suresh Meghnathi, 13/06/2022 – Initial Development
************************************************************************** */
@isTest
public class S3LinkFileTriggerHandlerTest {
	@testsetup static void createTestData(){
        // Create buckets
        NEILON__Folder__c bucket = S3LinkTestUtils.createFoldersForBucket('Test_Bucket1');
    }
    
    static testMethod void testBeforeInsert() {
        // Create account
        Account account = S3LinkTestUtils.createAccount();
        
        // Create case
        Case testCase = new Case(AccountId = account.Id);
        insert testCase; 
        
        // Create link
        ContentDocumentLink link = S3LinkTestUtils.createContentDocumentLink('Test.pdf', testCase.Id);
        
        // Create S3-File
        NEILON.apGlobalUtils.createS3LinkFilesForContentVersion(new Set<Id>{link.Id}, false, false, false);
        
        // Get file
        NEILON__File__c file = [Select Id, Name from NEILON__File__c Where NEILON__Account__c = :account.Id LIMIT 1];
        System.assertEquals(file.Name, 'Test.pdf');
    }
    
    static testMethod void testAfterInsert() {
    	// Create account
        Account account = s3LinkTestUtils.createAccount();
        
        // Create folder strcuture
        edCreateFolderStructureBatchable.createFolderStructure(new Set<Id> {account.Id});
        
        // Create content document link
        ContentDocumentLink contentDocumentLink = s3LinkTestUtils.createContentDocumentLink('TestTitle', account.Id);
        
        // Get content document
        ContentVersion contentVersion = [Select Id, ContentDocumentId From ContentVersion LIMIT 1];
            
        // Get bucket
       	NEILON__Folder__c folder = [Select Id From NEILON__Folder__c Where NEILON__Account__c = :account.Id LIMIT 1];
        
        // Get content document links
        contentDocumentLink = [Select Id, LinkedEntityId, ContentDocument.Id, ContentDocument.FileType, ContentDocument.ContentSize, ContentDocument.Title, ContentDocument.FileExtension 
                                                             From ContentDocumentLink Where Id =: contentDocumentLink.Id];
        // Create report
        edSalesforceFilesMigrationBatchable.createAmazonS3FileMigrationReport(new List<ContentDocumentLink>{contentDocumentLink}, new Map<String, NEILON__File__c>(), 'Record home folder not found');
        
        // Create new file
        NEILON__File__c file1 = new NEILON__File__c(Name= 'TestFile.pdf');
        file1.NEILON__Folder__c = folder.Id;
        file1.NEILON__Bucket_Name__c = 'Test_Bucket1';
        file1.NEILON__Extension__c = '.pdf';
        file1.NEILON__Size__c = 5000;
        file1.NEILON__Content_Type__c = 'image/png';
        file1.NEILON__Track_Download_History__c = true;
        file1.NEILON__Parent_Id__c = account.Id;
        file1.NEILON__Account__c = account.Id;
        file1.NEILON__Content_Document_Id__c = contentVersion.ContentDocumentId;
        file1.NEILON__Export_Attachment_Id__c = contentVersion.Id;
        insert file1;
        
        // Get reports
        List<Amazon_S3_File_Migration_Report__c> reports = [Select Id From Amazon_S3_File_Migration_Report__c Where Account__c =: account.Id And S3_File__c =: file1.Id];
        System.assertEquals(1, reports.size());
    }
}