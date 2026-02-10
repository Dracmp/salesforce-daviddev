@isTest
private class ContentDocumentLinkServiceTest {

    @isTest
    static void testSetAllUsersVisibility() {

        Lead lead = new Lead(
                FirstName='LeadService', LastName='Test1',
                Email='leadservice@test.com', Status= 'New'            
            );
        insert lead;

        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('Test data for the file'),
            IsMajorVersion = true
        );
        insert contentVersion;
          
        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :contentVersion.Id
        ];
    
        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = lead.Id,
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V',
            Visibility = 'InternalUsers'
        );
        insert new List<ContentDocumentLink>{ contentDocumentLink };

        List<ContentDocumentLink> cdl = [
            SELECT Id,LinkedEntityId,Visibility,ShareType
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :lead.Id 
            AND ContentDocumentId = :insertedContentVersion.ContentDocumentId
            AND Id = :contentDocumentLink.Id
        ];

        Test.startTest();
            ContentDocumentLinkService.setAllUsersVisibility(cdl);
        Test.stopTest();    

    }
}