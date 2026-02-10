public without sharing class EmailNotificationService {
    
    public interface IEmailNotificationService {
        void sendEmail (String[] toAddresses, String subject, String body);
        void sendEmailWithTemplate (Id recordId, Id targetId, String[] toAddresses, EmailTemplate template, Id orgWideEmailId);
        void sendEmailWithAttachment (String[] toAddresses, String subject, String body, Id contentDocumentId,  Id orgWideEmailId);
    }
    
    public without sharing class EmailNotificationServiceImpl implements IEmailNotificationService {
        
        public void sendEmail(String[] toAddresses, String subject, String body) {
            
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(toAddresses);
            mail.setSenderDisplayName('Salesforce Campmany');
            mail.setSubject(subject);
            mail.setPlainTextBody(body);
            
            try {
                Messaging.SendEmailResult[] results  = Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
                for (Messaging.SendEmailResult result : results) {
                    if (result.isSuccess()) {
                        System.debug('Email sent successfully.');
                    } else {
                        System.debug('Failed to send email: ' + result.getErrors()[0].getMessage());
                    }
                }
            } catch (Exception e) {
                System.debug('Error sending email: ' + e.getMessage());
            }
        }
        
        public void sendEmailWithTemplate(Id recordId, Id targetId, String[] toAddresses, EmailTemplate template, Id orgWideEmailId) {
            
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setTemplateId(template.Id);
            mail.setToAddresses(toAddresses);
            mail.setTargetObjectId(targetId);
            mail.setOrgWideEmailAddressId(orgWideEmailId);
            mail.setWhatId(recordId);
            mail.saveAsActivity = false;
            mail.setTreatTargetObjectAsRecipient(false);
            
            try {
                Messaging.SendEmailResult[] results = Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
                for (Messaging.SendEmailResult result : results) {
                    if (result.isSuccess()) {
                        System.debug('Email with template sent successfully.');
                    } else {
                        System.debug('Failed to send email with template: ' + result.getErrors()[0].getMessage());
                    }
                }
            } catch (Exception e) {
                System.debug('Error sending email with template: ' + e.getMessage());
            }
        }
        
        public void sendEmailWithAttachment (String[] toAddresses, String subject, String body, Id contentDocumentId,  Id orgWideEmailId) {
            
            try {
                ContentVersion cv = [
                    SELECT Id, Title, VersionData, IsLatest
                    FROM ContentVersion
                    WHERE ContentDocumentId = :contentDocumentId
                      AND IsLatest = true
                    LIMIT 1
                ];
            
                
                Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                String fileName = cv.Title.endsWithIgnoreCase('.pdf')
                    ? cv.Title
                    : cv.Title + '.pdf';
                attachment.setFileName(fileName);
                attachment.setBody(cv.VersionData);
                attachment.setContentType('application/pdf');
                
                
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setToAddresses(toAddresses);
                mail.setSubject(subject);
                mail.setPlainTextBody(body);
                mail.setOrgWideEmailAddressId(orgWideEmailId);
                
                mail.setFileAttachments(new List<Messaging.EmailFileAttachment>{ attachment });
                

                Messaging.SendEmailResult[] results =
                Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
                
                for (Messaging.SendEmailResult result : results) {
                    if (result.isSuccess()) {
                        System.debug('Email with template sent successfully.');
                    } else {
                        System.debug('Failed to send email with template: ' + result.getErrors()[0].getMessage());
                    }
                }
                
            } catch (Exception ex) {
                throw new AuraHandledException( 'Error general al enviar correo con adjunto: ' + ex.getMessage());
            }
        }
    }
}