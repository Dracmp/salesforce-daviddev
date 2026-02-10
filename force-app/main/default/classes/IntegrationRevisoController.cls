public without sharing class IntegrationRevisoController {
    
    private static final String BANK_ACCOUNT_BARCELONA = '572000000';
    private static final String BANK_ACCOUNT_MADRID = '572000001';

    public class PaymentDTO {
        public Id paymentId;
        public Id pedidoId;
        public Id accountId;
        
        // Customer
        public Long revisoCustomerNo;
        public String customerName;
        public String customerAddress;
        public String customerCity;
        public String customerPostal;
        public String customerCountry;
        public String customerEmail;
        public String customerPhone;
        public String customerDni;
        
        // Invoice
        public Date invoiceDate;
        public String paymentMethod;
        public Decimal amount;
        public Decimal stripeFee;
        public Decimal stripeDisputeFee;
        public Decimal amountPreIVA;
        public Decimal amountIVA;
        public String bankAccount;
        public String lawyerOffice;
        public String revisoStatus;
        public Boolean isRefund = false;
        public String claseServicio;
        public String tipoServicio;
        
        // Reviso
        public String revisoVoucherId;
        public Long revisoPaymentDocId;
        public String displayInvoiceNumber;
        public final String currencyCode = 'EUR';
        public final String vatPercent ='REP21' ;
        public final String serie = 'COB';

        public PaymentDTO(Payment__c pay) {
            if (pay == null) return;
            
            this.paymentId = pay.Id;
            this.pedidoId = pay.Pedido__c;
            this.accountId = pay.Account__c;
            
            if (pay.Pedido__r != null) {
                this.claseServicio = pay.Pedido__r.Clase_Servicio__c;
                this.tipoServicio = pay.Pedido__r.Type__c;
            }
            
            this.amount = pay.PaymentAmount__c;
            this.amountPreIVA = pay.Service__r != null ? pay.Service__r.Precio__c : null;
            this.amountIVA = pay.Service__r != null ? pay.Service__r.HonorariosIVA__c : null;
            this.invoiceDate = pay.PaymentDate__c;
            this.paymentMethod = pay.PaymentMethod__c;
            this.stripeFee = pay.Stripe_Fee__c;
            this.stripeDisputeFee = pay.Stripe_Dispute_Fee__c;
            
            if (pay.Account__r != null) {
                this.customerName = pay.Account__r.Name;
                this.customerAddress = pay.Account__r.PersonMailingStreet;
                this.customerCity = pay.Account__r.PersonMailingCity;
                this.customerPostal = pay.Account__r.PersonMailingPostalCode;
                this.customerCountry = pay.Account__r.PersonMailingCountry;
                this.customerEmail = pay.Account__r.PersonEmail;
                this.customerPhone = pay.Account__r.Phone;
                this.customerDni = pay.Account__r.DNI__pc;
                this.revisoCustomerNo = pay.Account__r.Customer_Reviso_Number__c != null ?
                    Long.valueOf(String.valueOf(pay.Account__r.Customer_Reviso_Number__c)) : null;
            }
            
            this.lawyerOffice = pay.Service__r != null && pay.Service__r.ContractLawyer__r != null
                ? pay.Service__r.ContractLawyer__r.City_custom__c
                : null;
            this.bankAccount = getBankAccount(pay);
            if (pay.Reviso_Invoice_Number__c != null) {
                this.displayInvoiceNumber = pay.Reviso_Invoice_Number__c;
            }
            this.revisoStatus = pay.Reviso_Status__c;
        }
        
        private String getBankAccount(Payment__c pay) {
            if (pay == null) {
                return BANK_ACCOUNT_BARCELONA;
            }

            String department = pay.Pedido__r != null ? pay.Pedido__r.Departamento__c : null;
            String lawyerCity = pay.Service__r != null && pay.Service__r.ContractLawyer__r != null
                ? pay.Service__r.ContractLawyer__r.City_custom__c
                : null;

            if (String.isNotBlank(department)) {
                System.debug('Department: ' + department);
                String depLower = department.toLowerCase();
                if (depLower.contains('madrid')) {
                    return BANK_ACCOUNT_MADRID;
                }
                if (depLower.contains('resto')) {
                    if (!String.isBlank(lawyerCity) && lawyerCity.toLowerCase().contains('madrid')) {
                        return BANK_ACCOUNT_MADRID;
                    }
                }
            }

            return BANK_ACCOUNT_BARCELONA;
        }
    }

    // Método principal que orquesta el proceso
    public static void processStandardPayment(PaymentDTO dto) {
        processStandardPayment(dto, true);
    }

    public static void processStandardPayment(PaymentDTO dto, Boolean enqueueAsync) {
        System.debug(dto);
        if (dto == null) return;
        
        Boolean shouldEnqueue = enqueueAsync == null ? true : enqueueAsync;

        try {
            // Paso 1: Crear/obtener customer en Reviso
            IntegrationRevisoService.upsertCustomer(dto);
            IntegrationResponse customerResponse = IntegrationRevisoService.getLastResponse();
            if (customerResponse == null || !customerResponse.isOk()) {
                String errorCode = customerResponse != null ? customerResponse.errorCode : 'NO_RESPONSE';
                String message = customerResponse != null ? customerResponse.message : 'No response from IntegrationRevisoService';
                throw new RevisoIntegrationException('upsertCustomer failed: ' + errorCode + ' - ' + message);
            }

            // Paso 2: Actualizar Account con customer number INMEDIATAMENTE
            if (shouldEnqueue) {
                updateAccountOnly(dto);
                System.enqueueJob(new RevisoProcessQueueable(dto));
            } else {
                RevisoProcessQueueable.processInline(dto, false);
            }
            
        } catch(Exception e) {
            handleControllerError('processStandardPayment', e, dto);
        } finally {
            if (!shouldEnqueue) {
                updateAccountOnly(dto);
            }
        }
    }

    public static void processWebPayment(PaymentDTO dto) {
        processWebPayment(dto, true);
    }

    public static void processWebPayment(PaymentDTO dto, Boolean enqueueAsync) {
        if (dto == null) return;
        
        Boolean shouldEnqueue = enqueueAsync == null ? true : enqueueAsync;

        try {
            IntegrationRevisoService.upsertWebCustomer(dto);
            IntegrationResponse customerResponse = IntegrationRevisoService.getLastResponse();
            if (customerResponse == null || !customerResponse.isOk()) return;

            // Paso 2: Actualizar Account con customer number INMEDIATAMENTE
            if (shouldEnqueue) {
                updateAccountOnly(dto);
                System.enqueueJob(new RevisoProcessQueueable(dto, true)); // true = isWeb
            } else {
                RevisoProcessQueueable.processInline(dto, true);
            }
            
        } catch(Exception e) {
            handleControllerError('processWebPayment', e, dto);
        } finally {
            if (!shouldEnqueue) {
                updateAccountOnly(dto);
            }
        }
    }

    private static void updateAccountOnly(PaymentDTO dto) {
        if (dto == null || dto.revisoCustomerNo == null || dto.accountId == null) return;
        
        try {
            Account acct = new Account(
                Id = dto.accountId,
                Customer_Reviso_Number__c = dto.revisoCustomerNo
            );
            Database.update(acct, false);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error updating Account: ' + e.getMessage());
        }
    }

    private static void handleControllerError(String operation, Exception e, PaymentDTO dto) {
        System.debug(LoggingLevel.ERROR, 'Error in ' + operation + ': ' + e.getMessage());
        
        Map<String, Object> contextData = new Map<String, Object>();
        if (dto != null) {
            contextData.put('paymentId', dto.paymentId);
            contextData.put('pedidoId', dto.pedidoId);
            contextData.put('accountId', dto.accountId);
        }
        contextData.put('operation', operation);
        contextData.put('exceptionType', e.getTypeName());
        contextData.put('errorMessage', e.getMessage());
        contextData.put('stackTrace', e.getStackTraceString());
        contextData.put('lineNumber', e.getLineNumber());
        
        IntegrationRevisoLogger.logIntegrationStep(
            operation,
            new IntegrationResponse(false, 'Controller error', 'CONTROLLER_ERROR'),
            contextData
        );
        
        sendErrorEmail(contextData, e.getMessage(), e.getStackTraceString());
    }

    private static void sendErrorEmail(Map<String, Object> contextData, String errorMessage, String stackTrace){
        EmailNotificationService.IEmailNotificationService emailService = new EmailNotificationService.EmailNotificationServiceImpl();
        
        List<User> usersWithPerm = [
            SELECT Email
            FROM User
            WHERE Email != null
            AND Id IN (
                SELECT AssigneeId
                FROM PermissionSetAssignment
                WHERE PermissionSet.Name = 'Reviso_Manage'
            )
        ];

        String[] toAddresses = new String[usersWithPerm.size()];

        for (Integer i = 0; i < usersWithPerm.size(); i++) {
            toAddresses[i] = usersWithPerm[i].Email;
        }
        
        if (!toAddresses.isEmpty()) {
            String subject = 'Error Integración Reviso – ' + contextData.get('operation');
            String body =
                'Ha fallado el proceso de pago:\n\n' +
                'Mensaje: ' + errorMessage + '\n\n' +
                'Contexto:\n';
            
            for (String key : contextData.keySet()) {
                body += '- ' + key + ': ' + String.valueOf(contextData.get(key)) + '\n';
            }
            
            body += '\nStack Trace:\n' + stackTrace + '\n';
            emailService.sendEmail(toAddresses,subject,body);
        }
    }

    public class RevisoIntegrationException extends Exception {}
}