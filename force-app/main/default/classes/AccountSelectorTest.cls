@IsTest
private class AccountSelectorTest {
    
    @TestSetup
    static void setupTestData() {
        Id rId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('PersonAccount')
            .getRecordTypeId();
        
        // Creamos 2 Person Accounts con correos en minúscula (como sueles almacenar)
        List<Account> accounts = new List<Account>{
            new Account(
                FirstName = 'John',
            LastName = 'Doe',
            DNI__pc = '53290377K',
            PersonEmail = 'john.doe@example.com',
            Phone = '+34123456789',
            StripeId__pc = 'cus_ABC123',
            RecordTypeId = rId
                ),
            new Account(
                FirstName = 'Jane',
            LastName = 'Smith',
            DNI__pc = '31500660K',
            PersonEmail = 'jane.smith@example.com',
            Phone = '+34987654321',
            StripeId__pc = 'cus_DEF456',
            RecordTypeId = rId
                )
        };
        insert accounts;
        
        // Aseguramos que PersonContactId esté poblado para pruebas dependientes
        accounts = [
            SELECT Id, PersonContactId, PersonEmail, StripeId__pc, Phone, DNI__pc
            FROM Account
            WHERE Id IN :new Map<Id, Account>(accounts).keySet()
        ];
        System.assertEquals(2, accounts.size(), 'El @TestSetup debe insertar 2 accounts');
        for (Account a : accounts) {
            System.assertNotEquals(null, a.PersonContactId, 'PersonContactId debe poblarse en Person Accounts');
        }
    }
    
    @IsTest
    static void testSelectById() {
        List<Account> insertedAccounts = [SELECT Id FROM Account];
        Set<Id> accountIds = new Set<Id>();
        for (Account acc : insertedAccounts) accountIds.add(acc.Id);
        
        AccountSelector sel = new AccountSelector();
        List<Account> result = sel.selectById(accountIds);
        
        System.assertEquals(
            insertedAccounts.size(),
        result.size(),
        'La cantidad de cuentas recuperadas debe coincidir'
            );
        for (Account acc : result) {
            System.assert(
                accountIds.contains(acc.Id),
            'El ID debe estar entre los insertados'
                );
        }
    }
    
    @IsTest
    static void testSelectByIdGuestUser() {
        List<Account> all = [SELECT Id FROM Account];
        Set<Id> ids = new Set<Id>();
        for (Account a : all) ids.add(a.Id);
        
        AccountSelector sel = new AccountSelector();
        Test.startTest();
        List<Account> result = sel.selectByIdGuestUser(ids);
        Test.stopTest();
        
        System.assertEquals(all.size(), result.size(), 'Debe devolver el mismo número de registros');
    }
    
    @IsTest
    static void testSelectByEmail_caseInsensitiveInput() {
        // Mezclamos mayúsculas en la entrada (la clase hace toLowerCase() en el Set)
        Set<String> emails = new Set<String>{
            'JOHN.DOE@EXAMPLE.COM', 'jane.smith@example.com', 'no.exist@example.com'
        };
        AccountSelector sel = new AccountSelector();
        List<Account> result = sel.selectByEmail(emails);
        
        System.assertEquals(2, result.size(), 'Debe recuperar solo 2 cuentas');
        // Validamos que los devueltos están entre los esperados (comparación en minúscula)
        Set<String> expected = new Set<String>{ 'john.doe@example.com', 'jane.smith@example.com' };
        for (Account a : result) {
            System.assert(
                expected.contains(a.PersonEmail != null ? a.PersonEmail.toLowerCase() : null),
            'El email devuelto debe coincidir con los esperados'
                );
        }
    }
    
    @IsTest
    static void testSelectByDni() {
        Set<String> dnis = new Set<String>{ '53290377K', '000000A', '31500660K' };
        AccountSelector sel = new AccountSelector();
        List<Account> result = sel.selectByDni(dnis);
        System.assertEquals(2, result.size(), 'Debe recuperar solo 2 cuentas por DNI');
    }
    
    @IsTest
    static void testSelectByPhone() {
        
        AccountSelector accountSelector = new AccountSelector();
        List<List<SObject>> searchResults = accountSelector.selectByPhone('+34123456789');
        
        System.assertNotEquals(null, searchResults, 'Los resultados de SOSL no deben ser null');
        
    }
    
    @IsTest
    static void testSelectByPersonContactId() {
        List<Account> accs = [
            SELECT Id, PersonContactId
            FROM Account
            WHERE PersonContactId != null
        ];
        Set<Id> contactIds = new Set<Id>();
        for (Account a : accs) contactIds.add(a.PersonContactId);
        
        AccountSelector sel = new AccountSelector();
        List<Account> result = sel.selectByPersonContactId(contactIds);
        
        System.assertEquals(
            accs.size(),
        result.size(),
        'Debe recuperar las mismas cuentas por PersonContactId'
            );
        Set<Id> returnedIds = new Set<Id>();
        for (Account a : result) returnedIds.add(a.Id);
        for (Account a : accs) {
            System.assert(returnedIds.contains(a.Id), 'La cuenta debe estar en el resultado');
        }
    }
    
    @IsTest
    static void testSelectByStripeCustomerId() {
        Set<String> stripeIds = new Set<String>{ 'cus_ABC123', 'cus_DEF456', 'cus_NOPE' };
        AccountSelector sel = new AccountSelector();
        List<Account> result = sel.selectByStripeCustomerId(stripeIds);
        
        System.assertEquals(2, result.size(), 'Debe recuperar solo 2 cuentas por StripeId__pc');
        Set<String> returnedStripeIds = new Set<String>();
        for (Account a : result) {
            returnedStripeIds.add(a.StripeId__pc);
        }
        System.assert(returnedStripeIds.contains('cus_ABC123'), 'Falta cus_ABC123');
        System.assert(returnedStripeIds.contains('cus_DEF456'), 'Falta cus_DEF456');
    }
    
    @IsTest
    static void testEmptyInputsReturnEmptyLists() {
        AccountSelector sel = new AccountSelector();
        
        List<Account> byIdEmpty = sel.selectById(new Set<Id>());
        System.assertEquals(0, byIdEmpty.size(), 'selectById con set vacío ⇒ lista vacía');
        
        List<Account> byIdGuestEmpty = sel.selectByIdGuestUser(new Set<Id>());
        System.assertEquals(0, byIdGuestEmpty.size(), 'selectByIdGuestUser con set vacío ⇒ lista vacía');
        
        List<Account> byEmailEmpty = sel.selectByEmail(new Set<String>());
        System.assertEquals(0, byEmailEmpty.size(), 'selectByEmail con set vacío ⇒ lista vacía');
        
        List<Account> byDniEmpty = sel.selectByDni(new Set<String>());
        System.assertEquals(0, byDniEmpty.size(), 'selectByDni con set vacío ⇒ lista vacía');
        
        List<Account> byPersonContactEmpty = sel.selectByPersonContactId(new Set<Id>());
        System.assertEquals(0, byPersonContactEmpty.size(), 'selectByPersonContactId vacío ⇒ lista vacía');
        
        List<Account> byStripeEmpty = sel.selectByStripeCustomerId(new Set<String>());
        System.assertEquals(0, byStripeEmpty.size(), 'selectByStripeCustomerId vacío ⇒ lista vacía');
    }
}