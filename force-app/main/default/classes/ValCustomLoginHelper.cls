public Inherited sharing class ValCustomLoginHelper {

    // Letras válidas para los DNI
    private static final String[] LETTERS = new List<String>{'T', 'R', 'W', 'A', 'G', 'M', 'Y', 'F', 'P', 'D', 'X', 'B', 'N', 'J', 'Z', 'S', 'Q', 'V', 'H', 'L', 'C', 'K', 'E'};
    
    // Método para validar un DNI
    public static Boolean validateDNI(String dni) {
        // Validación básica: la cadena no debe estar vacía y debe tener exactamente 9 caracteres
        if (String.isBlank(dni) || dni.length() != 9) {
            return false;
        }
        
        // Extraemos el primer carácter y la letra de control (convertida a mayúsculas)
        String firstChar = dni.substring(0, 1).toUpperCase();
        String letterPart = dni.substring(8).toUpperCase();
        String numberPart;
        
        // Si el primer carácter es un dígito, asumimos que es un DNI
        if (Pattern.matches('\\d', firstChar)) {
            numberPart = dni.substring(0, 8);
        } else {
            // Para un NIE, el primer carácter debe ser 'X', 'Y' o 'Z'
            if (firstChar == 'X') {
                numberPart = '0' + dni.substring(1, 8);
            } else if (firstChar == 'Y') {
                numberPart = '1' + dni.substring(1, 8);
            } else if (firstChar == 'Z') {
                numberPart = '2' + dni.substring(1, 8);
            } else {
                return false; // No es ni DNI ni NIE válido
            }
        }
        
        // Verificamos que la parte numérica contenga 8 dígitos
        if (!Pattern.matches('\\d{8}', numberPart)) {
            return false;
        }
        
        // Convertimos la parte numérica a entero y calculamos el índice de la letra
        Integer idNumber;
        try {
            idNumber = Integer.valueOf(numberPart);
        } catch (Exception e) {
            return false;
        }
        Integer remainder = Math.mod(idNumber, 23);
        String expectedLetter = LETTERS[remainder];
        
        // Comparamos la letra calculada con la letra proporcionada
        return expectedLetter.equals(letterPart);
    }

    public static void getExperienceUserByContact(Id ctcId, String email, ClientInfoWrapper ciw){
        List<User> usrList = [SELECT Id, UserName FROM User WHERE ContactId = :ctcId ];

        if (usrList.isEmpty()) {
            ciw.userAlreadyExists = false;
            ciw.userAlreadyExistsAndSameEmail = false;
        } else {
            ciw.userAlreadyExists = true;
            ciw.userAlreadyExistsAndSameEmail = (usrList[0].Username == email);

        }        
    }

    public static List<User> getExperienceUserByUsername(String username, Id ctcId){

        return [SELECT Id FROM User WHERE Username = :username AND Profile.Name = 'Campmany Valoraciones User' AND ContactId != :ctcId];         
    }

    public static void getOtherClientWithSameDNI(String dni, Id accId, ClientInfoWrapper ciw){

        List<Account> accs = [SELECT Id, PersonContactId FROM Account WHERE DNI__pc = :dni and Id != :accId];
        if (accs.isEmpty()) {
            ciw.otherClientSameDNI = false;
        } else {
            List<User> usrList = [SELECT Id FROM User WHERE ContactId = :accs[0].PersonContactId];
            ciw.otherClientSameDNI = true;
            ciw.otherClientSameDNIAndUser = !usrList.isEmpty();
        }
    }

    public static Valoracion__c getValoracion(String valoracionId) {

        return [SELECT  Id, Opportunity__c, Opportunity__r.AccountId, Opportunity__r.Account.DNI__pc, Opportunity__r.Account.PersonContactId, 
                        Opportunity__r.Account.PersonEmail, Opportunity__r.Account.FirstName, Opportunity__r.Account.LastName, Opportunity__r.Owner.Email, Stage__c
                FROM Valoracion__c
                WHERE Id = :valoracionId];
    }

    public static void sendEmailToOwner(ClientInfoWrapper ciw, Valoracion__c val) {
        String htmlBody = null;
        if (ciw.otherUserWIthSameEmail) {
            htmlBody = 'Hola '+ val.Opportunity__r.Account.FirstName +', <br/><br/> El cliente con esta valoracion, esta intentando crear un usuario pero ya existe otro usuario con su mismo username: '+URL.getOrgDomainUrl().toExternalForm()+'/'+'a15RR000005FKS4YAO'+'<br/><br/>Un saludo.<br/>';
        }
        if (ciw.otherClientSameDNI && ciw.otherClientSameDNIAndUser) {
            htmlBody = 'Hola '+ val.Opportunity__r.Account.FirstName +', <br/><br/> El cliente con esta valoracion, esta intentando crear un usuario pero ya existe otro cliente con el mismo DNI y tiene usuario de experience: '+URL.getOrgDomainUrl().toExternalForm()+'/'+'a15RR000005FKS4YAO'+'<br/><br/>Un saludo.<br/>';
        }
        if(ciw.userAlreadyExists && !ciw.userAlreadyExistsAndSameEmail) {
            htmlBody = 'Hola '+ val.Opportunity__r.Account.FirstName +', <br/><br/> El cliente con esta valoracion, esta intentando crear un usuario pero ya tiene otro usuario con un email distinto: '+URL.getOrgDomainUrl().toExternalForm()+'/'+'a15RR000005FKS4YAO'+'<br/><br/>Un saludo.<br/>';
        }
        if (ciw.otherClientSameDNI && !ciw.otherClientSameDNIAndUser) {
            htmlBody = 'Hola '+ val.Opportunity__r.Account.FirstName +', <br/><br/> El cliente con esta valoracion se le creado usuario pero hay que revisar por que hay otro cliente con el mismo DNI: '+URL.getOrgDomainUrl().toExternalForm()+'/'+'a15RR000005FKS4YAO'+'<br/><br/>Un saludo.<br/>';
        }

        if (String.isNotBlank(htmlBody)) {
            List<String> toAddresses = new List<String>();
            toAddresses.add(val.Opportunity__r.Owner.Email);
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(toAddresses);
            mail.setOrgWideEmailAddressId([SELECT Id, Address FROM OrgWideEmailAddress where address = 'valoraciones@campmanyabogados.com'].Id);
            mail.setSubject('Problema creacion user valoracion');
            mail.setHtmlBody(htmlBody);
            Messaging.SendEmailResult ser =Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail })[0];
            System.debug('ser: ' + ser);
        }    
    }

    public static void validationToUserRegisterdStage(Valoracion__c val) {
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{Valoracion__c.SObjectType}
        );

        val.Stage__c = 'Pendiente';

        uow.registerDirty(val);
        uow.commitWork();
    }

    public class ClientInfoWrapper{
        @AuraEnabled public Boolean dniInvalid;
        @AuraEnabled public Boolean otherClientSameDNI;
        @AuraEnabled public Boolean otherClientSameDNIAndUser;
        @AuraEnabled public Boolean userAlreadyExists;
        @AuraEnabled public Boolean userAlreadyExistsAndSameEmail;
        @AuraEnabled public Boolean otherUserWIthSameEmail;

        public ClientInfoWrapper(){
            this.otherClientSameDNI = false;
            this.otherUserWIthSameEmail = false;
            this.userAlreadyExists = false;
        }
    }
}