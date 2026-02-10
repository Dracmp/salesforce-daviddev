public without sharing class FormDespidoJuryoController {

    private static FormSubmissionService.FormSubmissionServiceInterface formSubmissionService = new FormSubmissionService.FormSubmissionServiceImpl();

    @AuraEnabled
    public static NeutrinoApiService.EmailValidationResponse validateEmail(String email) {
        return NeutrinoApiService.validateEmail(email);
    }

    @AuraEnabled
    public static NeutrinoApiService.PhoneValidationResponse validatePhone(String phone) {
        return NeutrinoApiService.validatePhone(phone, 'ES');
    }

    @AuraEnabled
    public static Map<String, Object> createFormSubmission() {  
        FormSubmission__c formSubmission = new FormSubmission__c(
            Source__c = 'Juryo'
        );        
        return formSubmissionService.createFormSubmission(formSubmission);  
    } 
        
    @AuraEnabled
    public static Boolean sendInfoCliente(String email, String name, String lastname, String phone) {
        MakeHookConfig__mdt config = [
            SELECT URL__c FROM MakeHookConfig__mdt WHERE DeveloperName = 'Default'
        ];
        String endPoint = config.URL__c;

        Map<String, Object> payload = new Map<String, Object>{
            'email' => email,
            'first_name' => name,
            'last_name' => lastname,
            'phone_number' => setPhonePrefix(phone)
        };

        HttpRequest req = new HttpRequest();
        req.setEndpoint(endPoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(payload));       

        try {
            Http http = new Http();
            HTTPResponse res = http.send(req);
            System.debug('Status: ' + res.getStatusCode());
            System.debug('Body: ' + res.getBody());
            return (res.getStatusCode() >= 200 && res.getStatusCode() < 300);
        } catch (Exception e) {
            System.debug('Error al enviar el webhook: ' + e.getMessage());
            return false;
        }        
    }

    private static String setPhonePrefix(String phone) {
        String fixPhone = phone;
        if (String.isNotBlank(phone)) {
            if (Pattern.compile('^\\+\\s*34').matcher(phone).find()) {
                fixPhone = phone.normalizeSpace();
            } else {
                fixPhone = '+34' + phone.normalizeSpace();
            }
        } 
        return fixPhone;           
    }
}