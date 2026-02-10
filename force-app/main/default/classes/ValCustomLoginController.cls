public without sharing class ValCustomLoginController {

    private static AccountService.AccountServiceInterface accountService = new AccountService.AccountServiceImpl();

    @AuraEnabled
    public static void updateStage(Id recordId) {

        Valoracion__c valoracion = [SELECT Id, Stage__c FROM Valoracion__c WHERE Id = :recordId LIMIT 1];
        if(valoracion.Stage__c == 'Calculadora'){
            valoracion.Stage__c = 'Pantalla Login';
            update valoracion;
        }        
    }

    @AuraEnabled(cacheable=true)
    public static Boolean isUserLoggedIn() {
        // Verifica si el usuario es el usuario de invitado (Guest)
        return !UserInfo.getUserType().equalsIgnoreCase('Guest');
    }

    @AuraEnabled
    public static ValCustomLoginHelper.ClientInfoWrapper validateClientInfo(String valoracionId, String dni) {

        ValCustomLoginHelper.ClientInfoWrapper ciw = new ValCustomLoginHelper.ClientInfoWrapper();

        //Se valida el dni
        if (!ValCustomLoginHelper.validateDNI(dni)) {
            ciw.dniInvalid = true;
            return ciw;
        }

        //Se obtiene la info de la valoración
        Valoracion__c val = ValCustomLoginHelper.getValoracion(valoracionId);

        //Se comprueba si ya hay un usuario con el mismo Username (El Username es igual al Email del cliente)
        List<User> usrListByUsername = ValCustomLoginHelper.getExperienceUserByUsername(val.Opportunity__r.Account.PersonEmail, val.Opportunity__r.Account.PersonContactId);
        if (!usrListByUsername.isEmpty()) {
            ciw.otherUserWIthSameEmail = true;
            ValCustomLoginHelper.sendEmailToOwner(ciw, val);
            return ciw;
        }

        //Se comprueba que haya otro cliente con el mismo dni y si existe, se comprueba que tenga ya un user en experience creado
        ValCustomLoginHelper.getOtherClientWithSameDNI(dni, val.Opportunity__r.AccountId, ciw);
        if (ciw.otherClientSameDNI && ciw.otherClientSameDNIAndUser) {
            ValCustomLoginHelper.sendEmailToOwner(ciw, val);
            return ciw;
        }

        //Se comprueba si el cliente ya tiene un usuario en la experience creado
        ValCustomLoginHelper.getExperienceUserByContact(val.Opportunity__r.Account.PersonContactId, val.Opportunity__r.Account.PersonEmail, ciw);
        if(ciw.userAlreadyExists){
            if (!ciw.userAlreadyExistsAndSameEmail) {
                ValCustomLoginHelper.sendEmailToOwner(ciw, val);
            }
            return ciw;
        }

        //Se actualiza el estado de la valoración
        if (val.Stage__c == 'Pendiente') update new Valoracion__c(Id = val.Id, Stage__c = 'DNI introducido');

        //Se actualiza el cliente con el DNI introducido siempre que este vacio
        if (val.Opportunity__r.Account.DNI__pc == '') update new Account(Id = val.Opportunity__r.AccountId, DNI__pc = dni);
            
        //Si no se cumple nada es que el usuario se puede crear sin problemas        
        return ciw;
    }

    @AuraEnabled
    public static String createUserAndLogin(String valoracionId, String password, String ciw) {
        ValCustomLoginHelper.ClientInfoWrapper clientInfo = (ValCustomLoginHelper.ClientInfoWrapper) JSON.deserializeStrict(ciw, ValCustomLoginHelper.ClientInfoWrapper.Class);
        Id profileIdCommunityId = [SELECT Id FROM Profile WHERE Name = 'Campmany Valoraciones User'].Id;
        
        Valoracion__c val = ValCustomLoginHelper.getValoracion(valoracionId);

        User user;
        if (clientInfo.userAlreadyExists && clientInfo.userAlreadyExistsAndSameEmail) {
            user = [SELECT Id, Username, Email, ContactId, isActive FROM User WHERE Username = :val.Opportunity__r.Account.PersonEmail];
            //Si el usuario esta inactivo lo activamos
            if (!user.isActive) {
                user.IsActive = true;
                update user;
            }
            System.setPassword(user.Id, password);
        } else {
            user = new User(
                FirstName           = val.Opportunity__r.Account.FirstName, 
                LastName            = val.Opportunity__r.Account.LastName,
                CommunityNickname   = val.Opportunity__r.Account.DNI__pc,
                DNI__c              = val.Opportunity__r.Account.DNI__pc,
                Email               = val.Opportunity__r.Account.PersonEmail,
                Alias               = (val.Opportunity__r.Account.FirstName.substring(0,1) + val.Opportunity__r.Account.LastName.substring(0,3)).toLowerCase(),
                ContactId           = val.Opportunity__r.Account.PersonContactId,
                ProfileId           = profileIdCommunityId,
                UserRoleId          = null,
                UserName            = val.Opportunity__r.Account.PersonEmail,
                EmailEncodingKey    = 'UTF-8',
                LanguageLocaleKey   = 'es',
                LocaleSidKey        = 'es_ES',
                TimeZoneSidKey      = 'Europe/Paris',
                IsActive            = true
            );

            // Se crea y establece la contraseña del usuario    
            // insert user;
            // System.setPassword(user.Id, password);
            Site.createExternalUser(user, val.Opportunity__r.AccountId, password);
        }

        //Se actualiza el estado de la valoración
        if (val.Stage__c == 'DNI introducido') ValCustomLoginHelper.validationToUserRegisterdStage(val);

        // Se Autentica al usuario en el experience
        String startUrl = '/s/';  // La página a la que se redirige después del login
        PageReference loginPage = Site.login(user.Username, password, startUrl);
        // List<Auth.VerificationMethod> methods = new List<Auth.VerificationMethod>();
        // methods.add(Auth.VerificationMethod.EMAIL);
        // PageReference loginPage = Site.passwordlessLogin(user.Id, methods, startURL);
        //Se envía email al owner si el cliente tiene el mismo DNI que otro cliente
        if (clientInfo.otherClientSameDNI && !clientinfo.otherClientSameDNIAndUser) {
            ValCustomLoginHelper.sendEmailToOwner(clientInfo, val);
        }
        if (loginPage != null || Test.isRunningTest()) {
            return loginPage?.getUrl()??'Site URL should be returned'; // Devuelve la URL de login exitosa
        } else {
            throw new AuraHandledException('Error al iniciar sesión.');
        }
    }

    @AuraEnabled
    public static String siteCreateExternalUser(String accountId){
        Account account = accountService.getFieldsAccountById(accountId);
        Blob dest = EncodingUtil.base64Decode(account.tempPass__c);
        Blob key = EncodingUtil.base64Decode(account.tempKey__c);
        Blob decrypted = Crypto.decryptWithManagedIv('AES256', key, dest);
        String decryptedText = decrypted.toString();       
        Id profileIdCommunityId = [SELECT Id FROM Profile WHERE Name = 'Campmany Valoraciones User'].Id; 

        User user;   
        user = new User(
            FirstName           = account.FirstName, 
            LastName            = account.LastName,
            CommunityNickname   = account.DNI__pc,
            DNI__c              = account.DNI__pc,
            Email               = account.PersonEmail,
            Alias               = (account.FirstName.substring(0,1) + account.LastName.substring(0,3)).toLowerCase(),
            ContactId           = account.PersonContactId,
            ProfileId           = profileIdCommunityId,
            UserRoleId          = null,
            UserName            = account.PersonEmail,
            EmailEncodingKey    = 'UTF-8',
            LanguageLocaleKey   = 'es',
            LocaleSidKey        = 'es_ES',
            TimeZoneSidKey      = 'Europe/Paris',
            IsActive            = true
        );

        Site.createExternalUser(user, accountId, decryptedText);

        String startUrl = '/s/';  
        PageReference loginPage = Site.login(user.Username, decryptedText, startUrl);       
       
        if (loginPage != null || Test.isRunningTest()) {
            return loginPage?.getUrl()??'Site URL should be returned'; 
        } else {
            throw new AuraHandledException('Error al iniciar sesión.');
        }
    }
}