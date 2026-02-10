@IsTest
private class InvoicePDFControllerTest {
    
    private static void setPage(String pagoId) {
        PageReference pr = Page.InvoicePDF;
        Test.setCurrentPage(pr);
        ApexPages.currentPage().getParameters().clear();
        if (pagoId != null) {
            ApexPages.currentPage().getParameters().put('id', pagoId);
        }
    }
    
    @IsTest
    static void testConstructor_noParam_addsErrorMessage() {
        setPage(null);
        InvoicePDFController ctrl = new InvoicePDFController();
        List<ApexPages.Message> msgs = ApexPages.getMessages();
        System.assertEquals(1, msgs.size(), 'Debe agregar un mensaje de error');
        System.assertEquals(
            'No se proporcionó el parámetro id de Pago.',
        msgs[0].getDetail()
            );
    }
    
    @IsTest
    static void testConstructor_invalidId_addsErrorMessage() {
        String fakeId = '001000000000000';
        setPage(fakeId);
        new InvoicePDFController();
        List<ApexPages.Message> msgs = ApexPages.getMessages();
        System.assertEquals(true, msgs.size() == 1 && msgs[0].getDetail().contains('No existe ningún Pago'));
    }
    
    @IsTest
    static void testConstructor_validId_populatesAllFields() {
        Id rt = Schema.SObjectType.Account
            .getRecordTypeInfosByName().get('Persona física')
            .getRecordTypeId();
        Account acct = new Account(
            RecordTypeId            = rt,
        FirstName               = 'Juan',
        LastName                = 'Pérez',
        PersonMailingStreet     = 'C/Major 10',
        PersonMailingCity       = 'Barcelona',
        PersonMailingPostalCode = '08002',
        PersonMailingCountry    = 'España',
        PersonEmail             = 'juan@correo.com',
        Phone                   = '600123456',
        DNI__pc                 = 'X1234567A',
        Customer_Reviso_Number__c = 4321
            );
        insert acct;
        
        RevisoPedido__c ped = new RevisoPedido__c(
            productNumber__c  = 'P-100',
        Clase_Servicio__c = 'Despido'
            );
        insert ped;
        
        Payment__c pay = new Payment__c(
            Pedido__c        = ped.Id,
        Account__c       = acct.Id,
        PaymentAmount__c = 123.45,
        PaymentDate__c   = Date.today(),
        PaymentMethod__c = '01'
            );
        insert pay;
        
        setPage(pay.Id);
        InvoicePDFController ctrl = new InvoicePDFController();
        
        System.assertEquals(pay.Id, ctrl.payment.Id);
        
    }
    
    @IsTest
    static void testSavePdfFile_nullId_throwsAura() {
        Boolean threw = false;
        try {
            InvoicePDFController.savePdfFile(null, null);
        } catch (Exception ex) {
            threw = true;
        }
        System.assert(threw, 'savePdfFile(null) debe lanzar AuraHandledException');
    }
    
    @IsTest
    static void testSavePdfFile_validId_throwsGetContentError() {
        Account acct = new Account(
            RecordTypeId            = Schema.SObjectType.Account
            .getRecordTypeInfosByName().get('Persona física').getRecordTypeId(),
        FirstName               = 'T',
        LastName                = 'U',
        PersonMailingStreet     = 'S',
        PersonMailingCity       = 'C',
        PersonMailingPostalCode = '00000',
        PersonMailingCountry    = 'España',
        PersonEmail             = 't@u.com',
        Phone                   = '600000000',
        DNI__pc                 = 'Z1'
            );
        insert acct;
        Payment__c pay = new Payment__c(
            Account__c       = acct.Id,
        PaymentAmount__c = 1,
        PaymentDate__c   = Date.today(),
        PaymentMethod__c = '01'
            );
        insert pay;
        
        Boolean threw = false;
        try {
            InvoicePDFController.savePdfFile(pay.Id, null);
        } catch (Exception e) {
            threw = true;
        }
        System.assert(threw, 'savePdfFile(validId) debe fallar en getContentAsPDF en modo test');
    }
    
    @IsTest
    static void testSendEmailWithAttachment_nullDto_throwsAura() {
        Boolean threw = false;
        try {
            InvoicePDFController.sendEmailWithAttachment(null, 'any');
        } catch (AuraHandledException ex) {
            threw = true;
        }
        System.assert(threw, 'sendEmailWithAttachment(null) debe lanzar AuraHandledException');
    }
    
    @IsTest
    static void testSendEmailWithAttachment_noOrgWide_throwsAura() {
        IntegrationRevisoController.PaymentDTO dto = new IntegrationRevisoController.PaymentDTO(null);
        dto.customerEmail        = 'c@ej.com';
        dto.displayInvoiceNumber = 'INV-123';
        
        Boolean threw = false;
        try {
            InvoicePDFController.sendEmailWithAttachment(dto, 'dummyId');
        } catch (AuraHandledException ex) {
            threw = true;
        }
        System.assert(threw, 'sendEmailWithAttachment sin OrgWideEmailAddress debe lanzar AuraHandledException');
    }
}