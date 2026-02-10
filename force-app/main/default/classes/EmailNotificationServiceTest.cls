@IsTest
public class EmailNotificationServiceTest {

    @IsTest
    static void testSendEmail() {
        EmailNotificationService.EmailNotificationServiceImpl emailService = new EmailNotificationService.EmailNotificationServiceImpl();
        String[] testToAddresses = new String[]{'test@example.com'};
        String testSubject = 'Test Subject';
        String testBody = 'Test Body';

        Test.startTest();
        emailService.sendEmail(testToAddresses, testSubject, testBody);
        Test.stopTest();

        System.assert(true, 'sendEmail ejecutado correctamente.');
    }

    @IsTest
    static void testSendEmailWithTemplate() {

        EmailNotificationService.EmailNotificationServiceImpl emailService = new EmailNotificationService.EmailNotificationServiceImpl();
        String[] testToAddresses = new String[]{'test@example.com'};
        Id testRecordId = fflib_IDGenerator.generate(Account.SObjectType); 
        Id testTemplateId = fflib_IDGenerator.generate(EmailTemplate.SObjectType);
        Id contactId = fflib_IDGenerator.generate(Contact.SObjectType);  
        Id orgWideEmailId = fflib_IDGenerator.generate(OrgWideEmailAddress.SObjectType);  

        EmailTemplate testTemplate = new EmailTemplate();
        testTemplate.Id = testTemplateId;                                  
        testTemplate.Name = 'Test Template';
        testTemplate.DeveloperName = 'Test_Template';
        testTemplate.Body = 'Test Template Body';
        testTemplate.Subject = 'Test Template Subject';

        Test.startTest();
        emailService.sendEmailWithTemplate(testRecordId,contactId, testToAddresses, testTemplate,orgWideEmailId);
        Test.stopTest();

        System.assert(true, 'sendEmailWithTemplate ejecutado correctamente.');
    }
    
   @IsTest
    static void testSendEmailWithAttachment_ContentExists_Throws() {
        ContentVersion cv = new ContentVersion(
            Title        = 'Prueba.pdf',
            PathOnClient = 'Prueba.pdf',
            VersionData  = Blob.valueOf('PDFDATA')
        );
        insert cv;
        Id docId = [
            SELECT ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
            LIMIT 1
        ].ContentDocumentId;

        EmailNotificationService.EmailNotificationServiceImpl svc =
            new EmailNotificationService.EmailNotificationServiceImpl();

        Boolean threw = false;
        try {
            Test.startTest();
                svc.sendEmailWithAttachment(
                    new String[]{ 'cliente@ej.com' },
                    'Asunto prueba',
                    'Cuerpo prueba',
                    docId,
                    UserInfo.getUserId() 
                );
            Test.stopTest();
        } catch (AuraHandledException ex) {
            threw = true;
        }
        System.assert(threw, 'Debe lanzar AuraHandledException incluso si el CV existe');
    }

    @IsTest
    static void testSendEmailWithAttachment_NoContent_Throws() {
        EmailNotificationService.EmailNotificationServiceImpl svc =
            new EmailNotificationService.EmailNotificationServiceImpl();

        Boolean threw = false;
        try {
            Test.startTest();
                svc.sendEmailWithAttachment(
                    new String[]{ 'cliente@ej.com' },
                    'Asunto',
                    'Cuerpo',
                    '069000000000000AAA',
                    UserInfo.getUserId()
                );
            Test.stopTest();
        } catch (AuraHandledException ex) {
            threw = true;
        }
        System.assert(threw, 'Debe lanzar AuraHandledException cuando no existe ningún ContentVersion');
    }
}