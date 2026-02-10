public without sharing class InvoicePDFController {
    
    private static final Decimal VAT_RATE = 0.21;
    
    public Payment__c        payment           { get; private set; }
    public List<LineWrapper> lines             { get; private set; }
    
    public String            accountName       { get; private set; }
    public String            accountStreet     { get; private set; }
    public String            accountCityPostal { get; private set; }
    public String            accountCountry    { get; private set; }
    public String            accountDni        { get; private set; }
    public String            revisoNumber      { get; private set; }
    public String            invoiceNumber     { get; private set; }
    public String            serviceClass      { get; private set; }
    public Date              dueDate           { get; private set; }
    public Decimal           netAmount         { get; private set; }
    public Decimal           vatAmount         { get; private set; }
    public Decimal           totalAmount       { get; private set; }
    
    public InvoicePDFController() {
        // Id del pago
        String pagoId = ApexPages.currentPage().getParameters().get('id');
        if (String.isBlank(pagoId)) {
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.ERROR,
            'No se proporcionó el parámetro id de Pago.'
                ));
            return;
        }
        
        String invoiceFromParam = ApexPages.currentPage().getParameters().get('invoiceNumber');
        
        PaymentSelector selector = new PaymentSelector();
        Payment__c pay = selector.selectForInvoicePdf((Id)pagoId);
        if (pay == null) {
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.ERROR,
            'No existe ningún Pago con id ' + pagoId
                ));
            return;
        }
        payment = pay;
        
        if (payment.Account__r != null) {
            accountName       = payment.Account__r.Name;
            accountStreet     = payment.Account__r.PersonMailingStreet;
            accountCityPostal = (payment.Account__r.PersonMailingPostalCode != null ? payment.Account__r.PersonMailingPostalCode + ' ' : '')
                + (payment.Account__r.PersonMailingCity != null ? payment.Account__r.PersonMailingCity : '');
            accountCountry    = payment.Account__r.PersonMailingCountry;
            accountDni        = payment.Account__r.DNI__pc;
            revisoNumber      = payment.Account__r.Customer_Reviso_Number__c != null
                ? String.valueOf(payment.Account__r.Customer_Reviso_Number__c)
                : '';
        }
        
        if (!String.isBlank(invoiceFromParam)) {
            invoiceNumber = invoiceFromParam;
        } else if (!String.isBlank(payment.Reviso_Invoice_Number__c)) {
            invoiceNumber = payment.Reviso_Invoice_Number__c;
        } else if (payment.Pedido__r != null && !String.isBlank(payment.Pedido__r.productNumber__c)) {
            invoiceNumber = payment.Pedido__r.productNumber__c;
        } else {
            invoiceNumber = payment.Name;
        }
        
        if (payment.Pedido__r != null) {
            serviceClass = payment.Pedido__r.Clase_Servicio__c;
        }
        
        if (payment.PaymentDate__c != null) {
            dueDate = payment.PaymentDate__c.addDays(30);
        }
        
        Decimal total = payment.PaymentAmount__c;
        totalAmount = total;
        Decimal netForLines = 0;
        if (total != null) {
            Decimal divisor      = 1 + VAT_RATE;
            Decimal calculatedNet = (total / divisor).setScale(2, System.RoundingMode.HALF_UP);
            netAmount = calculatedNet;
            vatAmount = (total - netAmount).setScale(2, System.RoundingMode.HALF_UP);
            netForLines = netAmount;
        } else {
            netAmount = 0;
            vatAmount = 0;
        }
        
        lines = new List<LineWrapper>{
            new LineWrapper(
                serviceClass,
            netForLines,
            '',
            netForLines,
            netForLines
                )
        };
    }
    
    @AuraEnabled
    public static String savePdfFile(Id paymentId, String displayInvoiceNumber)  {
        Payment__c pay = [
            SELECT Id, Name, Reviso_Invoice_Number__c, Pedido__r.productNumber__c
            FROM Payment__c
            WHERE Id = :paymentId
            LIMIT 1
        ];
        
        String invoiceNumber;
        if (!String.isBlank(displayInvoiceNumber)) {
            invoiceNumber = displayInvoiceNumber;
        } else if (!String.isBlank(pay.Reviso_Invoice_Number__c)) {
            invoiceNumber = pay.Reviso_Invoice_Number__c;
        } else if (pay.Pedido__r != null && !String.isBlank(pay.Pedido__r.productNumber__c)) {
            invoiceNumber = pay.Pedido__r.productNumber__c;
        } else {
            invoiceNumber = pay.Name;
        }
        
        PageReference pr = Page.InvoicePDF;
        pr.getParameters().put('id', (String)paymentId);
        pr.getParameters().put('invoiceNumber', invoiceNumber);
        
        Blob pdfBlob = pr.getContentAsPDF();
        
        ContentVersion cv = new ContentVersion();
        cv.Title        = 'Factura ' + invoiceNumber;
        cv.PathOnClient = 'Factura ' + invoiceNumber + '.pdf';
        cv.VersionData  = pdfBlob;
        insert cv;
        
        Id docId = [
            SELECT ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
        ].ContentDocumentId;
        
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = docId,
        LinkedEntityId    = pay.Id,
        ShareType         = 'V',
        Visibility        = 'AllUsers'
            );
        insert cdl;
        
        return (String)docId;
    }
    
    @AuraEnabled
    public static void sendEmailWithAttachment(IntegrationRevisoController.PaymentDTO dto, String pdfId) {
        try {
            String orgDisplayName = 'Finanzas de Campmany';
            List<OrgWideEmailAddress> owList = [
                SELECT Id
                FROM OrgWideEmailAddress
                WHERE DisplayName = :orgDisplayName
                LIMIT 1
            ];
            
            if (owList.isEmpty()) {
                throw new AuraHandledException('No se encontró la dirección de correo general de la organización: ' + orgDisplayName);
            }
            
            String asunto = 'Factura ' + dto.displayInvoiceNumber;
            String cuerpo = 'Buenos días ' + dto.customerName + ',\n\n'
                + 'Te confirmamos que hemos procesado tu pago y aquí tienes adjunta la factura.\n\n'
                + 'Cualquier duda, estamos a tu disposición.\n\n'
                + 'El equipo Campmany';
            
            EmailNotificationService.IEmailNotificationService mailService =
                new EmailNotificationService.EmailNotificationServiceImpl();
            
            mailService.sendEmailWithAttachment(
            new String[]{ dto.customerEmail },
            asunto,
            cuerpo,
            pdfId,
            owList[0].Id
                );
            
        } catch (Exception ex) {
            throw new AuraHandledException('Error enviando la factura: ' + ex.getMessage());
        }
    }
    
    public class LineWrapper {
        public String  name       { get; set; }
        public Decimal quantity   { get; set; }
        public String  unit       { get; set; }
        public Decimal unitPrice  { get; set; }
        public Decimal totalPrice { get; set; }
        
        public LineWrapper(String name, Decimal quantity, String unit, Decimal unitPrice, Decimal totalPrice) {
            this.name       = name;
            this.quantity   = quantity;
            this.unit       = unit;
            this.unitPrice  = unitPrice;
            this.totalPrice = totalPrice;
        }
    }
}