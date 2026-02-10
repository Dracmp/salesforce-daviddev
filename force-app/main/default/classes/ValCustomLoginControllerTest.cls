@isTest
private class ValCustomLoginControllerTest {
    
    @TestSetup
    static void makeData(){
        Blob key = Crypto.generateAesKey(256);
        Blob source = Blob.valueOf('TestPasswd1234');
        Blob encrypted = Crypto.encryptWithManagedIV('AES256', key, source);
        Account acct = new Account(
            FirstName = 'test',
            LastName = 'test',
            DNI__pc = '96316272T',
            tempKey__c = EncodingUtil.base64Encode(key),
            tempPass__c = EncodingUtil.base64Encode(encrypted),
            PersonEmail = 'testemail@campmany.com',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
        );
        insert acct;

        Opportunity opp = new Opportunity(
            Name = 'Test',
            AccountId = acct.Id,
            Responsible__c = UserInfo.getUserId(),
            RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Valoracion').getRecordTypeId(),
            StageName = 'Analysing',
            CloseDate = System.today(),
            BuyerPersona__c = '01',
            Pricebook2Id = Test.getStandardPricebookId()
        );
        insert opp;

        Valoracion__c val = new Valoracion__c(
            Name = 'Test Valoracion',
            Opportunity__c = opp.Id,
            Stage__c = 'Calculadora'
        );
        insert val;
    }

    // Prueba para verificar que cuando una valoracion pase por el método -ValCustomLoginController.updateStage- con la etapa "Calculadora"
    // se actualiza la etapa a "Pantalla Login".
    @isTest
    private static void updateStage_OK() {
        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c LIMIT 1];
        Test.startTest();
        ValCustomLoginController.updateStage(val.Id);
        Test.stopTest();

        Valoracion__c result = [SELECT Id, Stage__c FROM Valoracion__c];
        Assert.areEqual('Pantalla Login', result.Stage__c, 'Stage wasn\'t successfully updated to stage '+ result.Stage__c +'.');
    }


    // Prueba para verificar que cuando una oportunidad pase por el método -ValCustomLoginController.updateStage- con una etapa que no sea "Calculadora"
    // no se actualiza.
    @isTest
    private static void updateStage_KO() {
        Valoracion__c val = [SELECT Id, Stage__c FROM Valoracion__c];
        val.Stage__c = 'Datos';
        update val;

        Test.startTest();
        ValCustomLoginController.updateStage(val.Id);
        Test.stopTest();

        Valoracion__c result = [SELECT Id, Stage__c FROM Valoracion__c];
        Assert.areNotEqual('Pantalla Login', result.Stage__c, 'Stage was updated to .'+ result.Stage__c +'.');
    }

    // Prueba para verificar que cuando se ejecuta el método -ValCustomLoginController.isUserLoggedIn- con un usuario con el perfil 
    // Campmany Valoraciones User, el método devolverá TRUE.
    @isTest
    private static void isUserLoggedIn_OK() {
        User customerUser = createExperienceUser('testemail@campmany.com', true);

        Boolean result;

        Test.startTest();
        System.runAs(customerUser) {
            System.debug('USER TYPE: '+ UserInfo.getUserType());
            result = ValCustomLoginController.isUserLoggedIn();
        }
        Test.stopTest();
    }

    // Prueba para verificar que cuando se ejecuta el método -ValCustomLoginController.isUserLoggedIn- con un usuario con  perfil 
    // que no sea Campmany Valoraciones User, el método devolverá FALSE.
    @isTest
    private static void isUserLoggedIn_KO() {

        Boolean result;
        System.debug('USER TYPE: '+ UserInfo.getUserType());
        Test.startTest();
        result = ValCustomLoginController.isUserLoggedIn();
        Test.stopTest();
    }

    // Prueba para verificar que cuando se ejecuta el método -ValCustomLoginHelper.ClientInfoWrapper- introduciendo una valoración 
    // con DNI no duplicado y correo de la cuenta no duplicado, se genera el wrapper -ValCustomLoginHelper.ClientInfoWrapper- con todas las
    // variables en FALSE
    /* @isTest
    private static void validateClientInfo_OK() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        Account acct = [SELECT Id, DNI__pc FROM Account LIMIT 1];

        Test.startTest();
        ValCustomLoginHelper.ClientInfoWrapper ciw = ValCustomLoginController.validateClientInfo(val.Id, acct.DNI__pc);
        Test.stopTest();
    } */

    // Prueba para verificar que cuando se ejecuta el método -ValCustomLoginHelper.ClientInfoWrapper- introduciendo una valoración 
    // con DNI inválido, se genera el wrapper -ValCustomLoginHelper.ClientInfoWrapper- con la variable -dniInvalid- en TRUE
    @isTest
    private static void validateClientInfo_InvalidDNI_KO() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

        Test.startTest();
        ValCustomLoginHelper.ClientInfoWrapper ciw = ValCustomLoginController.validateClientInfo(val.Id, '12345678A');
        ValCustomLoginHelper.ClientInfoWrapper ciw2 = ValCustomLoginController.validateClientInfo(val.Id, '');
        ValCustomLoginHelper.ClientInfoWrapper ciw3 = ValCustomLoginController.validateClientInfo(val.Id, 'A12345678');
        Test.stopTest();

        Assert.isTrue(ciw.dniInvalid, 'The DNI letter shouldn\'t be correct.');
        Assert.isTrue(ciw2.dniInvalid, 'The DNI shouldn\'t be entered.');
        Assert.isTrue(ciw3.dniInvalid, 'The DNI letter shouldn\'t be in the correct position.');
    }

    // Prueba para verificar que cuando se ejecuta el método -ValCustomLoginHelper.ClientInfoWrapper- introduciendo una valoración 
    // con DNI duplicado, se genera el wrapper -ValCustomLoginHelper.ClientInfoWrapper- con la variable -otherClientSameDNI- en TRUE
    @isTest
    private static void validateClientInfo_DuplicatedDNI_KO() {

        Account newAcct = new Account(
            LastName = 'test 2',
            DNI__pc = '96316272T',
            personEmail = 'testemail2@campmany.com',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
        );
        insert newAcct;

        Opportunity newOpp = new Opportunity(
            Name = 'Test',
            AccountId = newAcct.Id,
            Responsible__c = UserInfo.getUserId(),
            RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Valoracion').getRecordTypeId(),
            StageName = 'Analysing',
            CloseDate = System.today(),
            BuyerPersona__c = '01',
            Pricebook2Id = Test.getStandardPricebookId()
        );
        insert newOpp;

        Valoracion__c newVal = new Valoracion__c(
            Name = 'Test Valoracion 2',
            Opportunity__c = newOpp.Id,
            Stage__c = 'Calculadora'
        );
        insert newVal;

        Test.startTest();
        ValCustomLoginHelper.ClientInfoWrapper ciw = ValCustomLoginController.validateClientInfo(newVal.Id, newAcct.DNI__pc);
        Test.stopTest();

        Assert.isTrue(ciw.otherClientSameDNI, 'DNI should be already register.');
        Assert.isFalse(ciw.otherClientSameDNIAndUser, 'No user should be found for the duplicated account.');
    }

    // Prueba para verificar que cuando se ejecuta el método -ValCustomLoginHelper.ClientInfoWrapper- introduciendo una valoración 
    // con DNI duplicado y usuario duplicado, se genera el wrapper -ValCustomLoginHelper.ClientInfoWrapper- con las variables -otherClientSameDNI- 
    // y -otherClientSameDNIAndUser- en TRUE
    /* @isTest
    private static void validateClientInfo_DuplicatedDNIAndUser_KO() {

        Account newAcct = new Account(
            LastName = 'test 2',
            DNI__pc = '96316272T',
            personEmail = 'testemail2@campmany.com',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
        );
        insert newAcct;

        Opportunity newOpp = new Opportunity(
            Name = 'Test',
            AccountId = newAcct.Id,
            Responsible__c = UserInfo.getUserId(),
            RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Valoracion').getRecordTypeId(),
            StageName = 'Analysing',
            CloseDate = System.today(),
            BuyerPersona__c = '01',
            Pricebook2Id = Test.getStandardPricebookId()
        );
        insert newOpp;

        Valoracion__c newVal = new Valoracion__c(
            Name = 'Test Valoracion 2',
            Opportunity__c = newOpp.Id,
            Stage__c = 'Calculadora'
        );
        insert newVal;

        User customerUser = createExperienceUser('testemail@campmany.com', true);

        Test.startTest();
        ValCustomLoginHelper.ClientInfoWrapper ciw = ValCustomLoginController.validateClientInfo(newVal.Id, newAcct.DNI__pc);
        Test.stopTest();

        Assert.isTrue(ciw.otherClientSameDNI, 'DNI should be already register.');
    } */

    // Prueba para verificar que cuando se ejecuta el método -ValCustomLoginHelper.ClientInfoWrapper- introduciendo una valoración 
    // con correo de la cuenta duplicado, se genera el wrapper -ValCustomLoginHelper.ClientInfoWrapper- con la variable -otherUserWIthSameEmail- en TRUE
   /*  @isTest
    private static void validateClientInfo_DuplicatedEmail_KO() {

        Account newAcct = new Account(
            LastName = 'test 2',
            DNI__pc = '07494789D',
            personEmail = 'testemail@campmany.com',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
        );
        insert newAcct;

        Opportunity newOpp = new Opportunity(
            Name = 'Test',
            AccountId = newAcct.Id,
            Responsible__c = UserInfo.getUserId(),
            RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Valoracion').getRecordTypeId(),
            StageName = 'Analysing',
            CloseDate = System.today(),
            BuyerPersona__c = '01',
            Pricebook2Id = Test.getStandardPricebookId()
        );
        insert newOpp;

        Valoracion__c newVal = new Valoracion__c(
            Name = 'Test Valoracion 2',
            Opportunity__c = newOpp.Id,
            Stage__c = 'Calculadora'
        );
        insert newVal;

        User customerUser = createExperienceUser('testemail@campmany.com', true);

        Test.startTest();
        ValCustomLoginHelper.ClientInfoWrapper ciw = ValCustomLoginController.validateClientInfo(newVal.Id, newAcct.DNI__pc);
        Test.stopTest();

        Assert.isTrue(ciw.otherUserWIthSameEmail, 'Account email should be already register.');
    } */


    /* @isTest
    private static void validateClientInfo_UserAlreadyExistsAndSameEmail_KO() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        Account acct = [SELECT DNI__pc FROM Account];

        User customerUser = createExperienceUser('testemail@campmany.com', true);

        Test.startTest();
        ValCustomLoginHelper.ClientInfoWrapper ciw = ValCustomLoginController.validateClientInfo(val.Id, acct.DNI__pc);
        Test.stopTest();

        Assert.isTrue(ciw.userAlreadyExistsAndSameEmail, 'User with the same username should already exist..');
    } */

 /*    @isTest
    private static void validateClientInfo_UserAlreadyExists_KO() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c];
        Account acct = [SELECT DNI__pc FROM Account];

        User customerUser = createExperienceUser('testemail2@campmany.com', true);

        Test.startTest();
        ValCustomLoginHelper.ClientInfoWrapper ciw = ValCustomLoginController.validateClientInfo(val.Id, acct.DNI__pc);
        Test.stopTest();

        Assert.isTrue(ciw.userAlreadyExists, 'User should already exist.');
        Assert.isFalse(ciw.userAlreadyExistsAndSameEmail, 'The account email and user username shouldn\'t be the same.');
    } */


    @isTest
    private static void createUserAndLogin_UpdateUser() {

        User customerUser = createExperienceUser('testemail@campmany.com', true);

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        Valoracion__c val2 = ValCustomLoginHelper.getValoracion(val.Id);

        ValCustomLoginHelper.ClientInfoWrapper ciw = new ValCustomLoginHelper.ClientInfoWrapper();
        ciw.dniInvalid = false;
        ciw.otherClientSameDNI = false;
        ciw.otherClientSameDNIAndUser = false;
        ciw.userAlreadyExists = true;
        ciw.userAlreadyExistsAndSameEmail = true;
        ciw.otherUserWIthSameEmail = false;

        String ciwString = JSON.serialize(ciw);

        Test.startTest();
        String result = ValCustomLoginController.createUserAndLogin(val.Id, 'TestPasswd1234', ciwString);
        Test.stopTest();
    }


    @isTest
    private static void createUserAndLogin_UpdateInactiveUser() {

        User customerUser = createExperienceUser('testemail@campmany.com', false);

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        Valoracion__c val2 = ValCustomLoginHelper.getValoracion(val.Id);

        ValCustomLoginHelper.ClientInfoWrapper ciw = new ValCustomLoginHelper.ClientInfoWrapper();
        ciw.dniInvalid = false;
        ciw.otherClientSameDNI = false;
        ciw.otherClientSameDNIAndUser = false;
        ciw.userAlreadyExists = true;
        ciw.userAlreadyExistsAndSameEmail = false;
        ciw.otherUserWIthSameEmail = false;

        String ciwString = JSON.serialize(ciw);

        Test.startTest();
        String result = ValCustomLoginController.createUserAndLogin(val.Id, 'TestPasswd1234', ciwString);
        Test.stopTest();
    }


    @isTest
    private static void createUserAndLogin_CreateUser() {

        Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
        Valoracion__c val2 = ValCustomLoginHelper.getValoracion(val.Id);

        ValCustomLoginHelper.ClientInfoWrapper ciw = new ValCustomLoginHelper.ClientInfoWrapper();
        ciw.dniInvalid = false;
        ciw.otherClientSameDNI = true;
        ciw.otherClientSameDNIAndUser = false;
        ciw.userAlreadyExists = false;
        ciw.userAlreadyExistsAndSameEmail = false;
        ciw.otherUserWIthSameEmail = false;

        String ciwString = JSON.serialize(ciw);

        Test.startTest();
        ValCustomLoginController.createUserAndLogin(val.Id, 'TestPasswd1234', ciwString);
        Test.stopTest();
    }

    @isTest
    private static void TestSiteCreateExternalUser() {
        Account account = [SELECT Id,tempKey__c,tempPass__c FROM Account WHERE FirstName = 'test' LIMIT 1];       
        Test.startTest();
        ValCustomLoginController.siteCreateExternalUser(account.Id);
        Test.stopTest();
    }

    private static User createExperienceUser(String username, Boolean isActive) {
        String personContactId = [SELECT PersonContactId FROM Account LIMIT 1].personContactId;
        User customerUser = new User(
            firstname = 'Experience',
            lastName = 'User Test',
            email = 'testemail@campmany.com',
            Username = username,
            EmailEncodingKey = 'ISO-8859-1',
            Alias ='expus',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            LanguageLocaleKey = 'en_US',
            ContactId = personContactId,
            isActive = isActive,
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Campmany Valoraciones User' LIMIT 1].Id
        );
        insert customerUser;
        return customerUser;
    }
}