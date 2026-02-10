@IsTest
private class AccountServiceTest {

    @testSetup
    static void setup() {
         List<Lead> leads = new List<Lead>{
            new Lead(
                FirstName='LeadService', LastName='Test1',
                Email='leadservice@test.com', Status= 'New'            
            )
        };
        insert leads;

        List<Account> accounts = new List<Account>{
            new Account(
                FirstName='Account1', LastName='Test1',
                PersonEmail='acc1@test.com', 
                Phone='+34111111111',
                DNI__pc = '56477102G',
                Province__pc='08', // Barcelona
                Notas__pc = 'Hola mundo', // Suponiendo campo texto
                RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                                .get('PersonAccount').getRecordTypeId()
            ),
            new Account(
                FirstName='Account2', LastName='Test2',
                PersonEmail='acc2@test.com',
                Phone='+34222222222',
                Province__pc='28', // Madrid
                Notas__pc = 'Otra nota',
                RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                                .get('PersonAccount').getRecordTypeId()
            )
        };
        insert accounts;
    }

    @IsTest
    static void testFindDuplicatesByEmail() {
        Account a = new Account(
            FirstName='John', LastName='Doe',
            PersonEmail='john.doe@example.com',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                            .get('PersonAccount').getRecordTypeId()
        );
        insert a;

        AccountService.AccountServiceImpl svc = new AccountService.AccountServiceImpl();
        Map<String, Object> result = svc.findDuplicatesByEmail('john.doe@example.com');

        Map<Id, Account> accountsMap = (Map<Id, Account>) result.get('accounts');
        System.assertEquals(1, accountsMap.size(), 'Debe encontrarse exactamente 1 cuenta con ese email');
        System.assertEquals(true, result.get('found'), 'found debe ser true cuando se encuentra al menos una cuenta');
    }

    @IsTest
    static void testFindDuplicatesByDNI() {
        Account a = new Account(
            FirstName='Test', LastName='Dni',
            DNI__pc='53290377K',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                            .get('PersonAccount').getRecordTypeId()
        );
        insert a;

        AccountService.AccountServiceImpl svc = new AccountService.AccountServiceImpl();
        Map<String, Object> result = svc.findDuplicatesByDNI('53290377K');

        Map<Id, Account> accountsMap = (Map<Id, Account>) result.get('accounts');
        System.assertEquals(1, accountsMap.size(), 'Debe encontrarse exactamente 1 cuenta con ese dni');
        System.assertEquals(true, result.get('found'), 'Found debe ser true cuando se encuentra al menos una cuenta');
    }
    
    @IsTest
    static void testFindNoDuplicatesByDNI() {
        AccountService.AccountServiceImpl svc = new AccountService.AccountServiceImpl();
        Map<String, Object> result = svc.findDuplicatesByDNI('');

        Map<Id, Account> accountsMap = (Map<Id, Account>) result.get('accounts');
        System.assertEquals(0, accountsMap.size(), 'Debe encontrarse exactamente 0 cuenta con ese dni');
    } 

    @IsTest
    static void testFindDuplicatesByPhone() {
        Account a = new Account(
            FirstName='Jane', LastName='Smith',
            Phone='+34611111111',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                            .get('PersonAccount').getRecordTypeId()
        );
        insert a;

        AccountService.AccountServiceImpl svc = new AccountService.AccountServiceImpl();
        
        Map<String, Object> result = svc.findDuplicatesByPhone('+34611111111');
        Map<Id, Account> accountsMap = (Map<Id, Account>) result.get('accounts');
        System.assertEquals(0, accountsMap.size(), 'Debe encontrarse exactamente 1 cuenta');
    }

    @IsTest
    static void testNoFindDuplicatesByPhone() {      
        AccountService.AccountServiceImpl svc = new AccountService.AccountServiceImpl();
        
        Map<String, Object> result = svc.findDuplicatesByPhone('');
        Map<Id, Account> accountsMap = (Map<Id, Account>) result.get('accounts');
        System.assertEquals(0, accountsMap.size(), 'Debe encontrarse exactamente 0 cuentas');
    }

    @IsTest
    static void testIsAccount() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        System.assertEquals(true, AccountService.isAccount(acc.Id), 'Este Id corresponde a Account, debe ser true');

        Contact c = new Contact(LastName='TestContact');
        insert c;
        System.assertEquals(false, AccountService.isAccount(c.Id), 'Este Id corresponde a Contact, debe ser false');
    }

    @IsTest
    static void testGetObjectNameFromId() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        String objectName = AccountService.getObjectNameFromId(acc.Id);
        System.assertEquals('Account', objectName, 'Debe retornar "Account" para Id de una cuenta');
    }

    @IsTest
    static void testGetDisplayName() {
        String nameLabel = AccountService.getDisplayName('Name', 'DocumentName', 'UserProvidedName');
        System.assertEquals('Account Name', nameLabel,
            'Debe devolver la etiqueta del campo Name en Account');

        String otherLabelBlank = AccountService.getDisplayName('Other', 'DocumentName', '');
        System.assertEquals('DocumentName', otherLabelBlank,
            'Si el field es "Other" y no hay userProvidedName, debe usar DocumentName');

        String otherLabelNonBlank = AccountService.getDisplayName('Other', 'DocumentName', 'MiNombre');
        System.assertEquals('MiNombre', otherLabelNonBlank,
            'Si el field es "Other" y hay userProvidedName, debe usarlo');
    }

    @IsTest
    static void testSetPhonePrefix() {
        Account a1 = new Account(
            FirstName='Phone1', LastName='Test1', Phone='+34123456789',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                            .get('PersonAccount').getRecordTypeId()
        );
        Account a2 = new Account(
            FirstName='Phone2', LastName='Test2', Phone='+34987654321',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                            .get('PersonAccount').getRecordTypeId()
        );
        insert new List<Account>{ a1, a2 };


        List<Account> accs = [
            SELECT Id, Phone
            FROM Account
            WHERE Id IN :new List<Id>{a1.Id, a2.Id}
        ];


        AccountService.setPhonePrefix(accs);

        System.assertEquals('+34123456789', accs[0].Phone);

        System.assertEquals('+34987654321', accs[1].Phone);
    }


    @IsTest
    static void testGetDepartment() {
        System.assertEquals('1 - Barcelona', AccountService.getDepartment('08'),
            '08 corresponde a Barcelona');
        System.assertEquals('2 - Madrid', AccountService.getDepartment('28'),
            '28 corresponde a Madrid');
        System.assertEquals('3 - Resto de España', AccountService.getDepartment('01'),
            '01 corresponde a Resto de España');
        System.assertEquals('1 - Barcelona', AccountService.getDepartment('99'),
            'Si no coincide, vuelve a Barcelona por defecto');
        System.assertEquals('1 - Barcelona', AccountService.getDepartment(''),
            'Si está vacío, también vuelve a Barcelona');
    }


    @IsTest
    static void testSetNotesCharCount() {
        List<Account> accs = [
            SELECT Id, Notas__pc, NotesCharCount__c
            FROM Account
            LIMIT 2
        ];

        accs[0].Notas__pc = 'Hello';
        accs[1].Notas__pc = '';

        AccountService.setNotesCharCount(accs);

        System.assertEquals(5, accs[0].NotesCharCount__c, 'Debe ser la longitud de "Hello"');
        System.assertEquals(0, accs[1].NotesCharCount__c, 'Si está en blanco, 0');
    }

    @IsTest
    static void testGetFieldsAccountById() {
        AccountService.AccountServiceImpl svc = new AccountService.AccountServiceImpl();
        Account account = [SELECT Id,FirstName,LastName,DNI__pc,PersonEmail,Phone,PersonContactId,tempKey__c,tempPass__c FROM Account WHERE FirstName = 'Account1' LIMIT 1]; 
        Test.startTest();
        System.assertEquals(account, svc.getFieldsAccountById(account.Id), 'Esta Cuenta contiene información');
        Test.stopTest();    
    }

    @IsTest
    static void testUpdateFields() {
        AccountService.AccountServiceImpl svc = new AccountService.AccountServiceImpl();
        Account account = [SELECT Id FROM Account WHERE FirstName = 'Account2' LIMIT 1]; 
        Test.startTest();
        svc.updateFields(account);
        Test.stopTest();    
    }

    @IsTest
    static void testSetOwner() {
        Account account = [SELECT Id FROM Account WHERE FirstName = 'Account2' LIMIT 1]; 
        Set<Id> accounts = new Set<Id>();
        accounts.add(account.Id);
        Test.startTest();
        AccountService.setOwner(accounts);
        Test.stopTest();    
    }
}