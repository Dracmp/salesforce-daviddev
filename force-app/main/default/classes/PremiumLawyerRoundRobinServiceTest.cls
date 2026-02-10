@IsTest
public class PremiumLawyerRoundRobinServiceTest {
    
    @TestSetup
    static void makeData() {
        // Crear usuarios de prueba que coincidan con los registros de metadatos personalizados
        List<User> testUsers = new List<User>();
        for(Integer i = 0; i < 4; i++) {
            Profile p = [SELECT Id FROM Profile WHERE Name='Standard User'];
            User u = new User(
                Alias = 'lawyer' + i,
                Email = 'lawyer' + i + '@testorg.com',
                EmailEncodingKey = 'UTF-8',
                LastName = 'Testing' + i,
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                ProfileId = p.Id,
                TimeZoneSidKey = 'America/Los_Angeles',
                UserName = 'premiumlawyer' + i + '@testorg.com'
            );
            testUsers.add(u);
        }
        insert testUsers;
        
        // Obtener el RecordType para cuentas personales
        Id personAccountRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('PersonAccount').getRecordTypeId();
        
        // Crear cuentas personales de prueba con diferentes personas
        List<Account> testAccounts = new List<Account>();
        
        // Cuenta tipo A
        Account accA = new Account(
            FirstName = 'Test A',
            LastName = 'Account',
            PersonEmail = 'testa@test.com',
            RecordTypeId = personAccountRecordTypeId,
            Customer_Persona__pc = 'A - IP baja médica'
        );
        testAccounts.add(accA);
        
        // Cuenta tipo B
        Account accB = new Account(
            FirstName = 'Test B',
            LastName = 'Account',
            PersonEmail = 'testb@test.com',
            RecordTypeId = personAccountRecordTypeId,
            Customer_Persona__pc = 'B - IP otros'
        );
        testAccounts.add(accB);
        
        // Cuenta tipo C
        Account accC = new Account(
            FirstName = 'Test C',
            LastName = 'Account',
            PersonEmail = 'testc@test.com',
            RecordTypeId = personAccountRecordTypeId,
            Customer_Persona__pc = 'C - Pensionista'
        );
        testAccounts.add(accC);
        
        // Cuenta tipo D
        Account accD = new Account(
            FirstName = 'Test D',
            LastName = 'Account',
            PersonEmail = 'testd@test.com',
            RecordTypeId = personAccountRecordTypeId,
            Customer_Persona__pc = 'D - Otros'
        );
        testAccounts.add(accD);
        
        insert testAccounts;
    }
    
    @IsTest
    static void testGetPremiumLawyerTypeA() {
        Account acc = [SELECT Id, PersonEmail, Customer_Persona__pc, Round_Robin_Autonumber__pc 
                      FROM Account 
                      WHERE Customer_Persona__pc = 'A - IP baja médica' 
                      LIMIT 1];
        update acc;
        
        Test.startTest();
        List<User> result = PremiumLawyerRoundRobinService.getPremiumLawyer(new List<Id>{acc.Id});
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'El resultado no debe ser nulo');
        System.assertEquals(1, result.size(), 'Debe devolver exactamente un abogado');
    }
    
    @IsTest
    static void testGetPremiumLawyerTypeB() {
        Account acc = [SELECT Id, PersonEmail, Customer_Persona__pc, Round_Robin_Autonumber__pc 
                      FROM Account 
                      WHERE Customer_Persona__pc = 'B - IP otros' 
                      LIMIT 1];
        update acc;
        
        Test.startTest();
        List<User> result = PremiumLawyerRoundRobinService.getPremiumLawyer(new List<Id>{acc.Id});
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'El resultado no debe ser nulo');
        System.assertEquals(1, result.size(), 'Debe devolver exactamente un abogado');
    }
    
    @IsTest
    static void testGetPremiumLawyerTypeC() {
        Account acc = [SELECT Id, PersonEmail, Customer_Persona__pc, Round_Robin_Autonumber__pc 
                      FROM Account 
                      WHERE Customer_Persona__pc = 'C - Pensionista' 
                      LIMIT 1];
        update acc;
        
        Test.startTest();
        List<User> result = PremiumLawyerRoundRobinService.getPremiumLawyer(new List<Id>{acc.Id});
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'El resultado no debe ser nulo');
        System.assertEquals(1, result.size(), 'Debe devolver exactamente un abogado');
    }
    
    @IsTest
    static void testGetPremiumLawyerTypeD() {
        Account acc = [SELECT Id, PersonEmail, Customer_Persona__pc, Round_Robin_Autonumber__pc 
                      FROM Account 
                      WHERE Customer_Persona__pc = 'D - Otros' 
                      LIMIT 1];
        update acc;
        
        Test.startTest();
        List<User> result = PremiumLawyerRoundRobinService.getPremiumLawyer(new List<Id>{acc.Id});
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'El resultado no debe ser nulo');
        System.assertEquals(1, result.size(), 'Debe devolver exactamente un abogado');
    }
    
    @IsTest
    static void testGetPremiumLawyerNullPersona() {
        Account acc = [SELECT Id, PersonEmail, Customer_Persona__pc, Round_Robin_Autonumber__pc 
                      FROM Account 
                      WHERE Customer_Persona__pc = 'A - IP baja médica' 
                      LIMIT 1];
        acc.Customer_Persona__pc = null;
        update acc;
        
        Test.startTest();
        List<User> result = PremiumLawyerRoundRobinService.getPremiumLawyer(new List<Id>{acc.Id});
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'El resultado no debe ser nulo');
        System.assertEquals(1, result.size(), 'Debe devolver exactamente un abogado');
    }
    
    @IsTest
    static void testGetPremiumLawyerMultipleAccounts() {
        List<Account> accounts = [SELECT Id, PersonEmail, Customer_Persona__pc, Round_Robin_Autonumber__pc 
                                FROM Account];
        List<Id> accountIds = new List<Id>();
        for(Account acc : accounts) {
            accountIds.add(acc.Id);
        }
        
        Test.startTest();
        List<User> result = PremiumLawyerRoundRobinService.getPremiumLawyer(accountIds);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'El resultado no debe ser nulo');
        System.assertEquals(accounts.size(), result.size(), 'Debe devolver un abogado por cada cuenta');
    }
}