@isTest
private class BTCAccountPhoneCleanTest {

    @isTest
    static void testBatchPhoneCleaning() {
        List<Account> testAccounts = new List<Account>();

        // Intentar detectar un RecordType de Person Account
        Id personRtId = null;
        try {
            personRtId = [
                SELECT Id FROM RecordType 
                WHERE SObjectType = 'Account' AND IsPersonType = true 
                LIMIT 1
            ].Id;
        } catch (Exception e) {
            personRtId = null;
        }

        // Cuentas tipo empresa (pueden usar Name)
        testAccounts.add(new Account(Name = 'Empresa A', Phone = '612 345 678'));
        testAccounts.add(new Account(Name = 'Empresa B', Phone = '+3434 987654321'));
        testAccounts.add(new Account(Name = 'Empresa C', Phone = '+34612345678'));
        testAccounts.add(new Account(Name = 'Empresa D', Phone = '+9991234567890'));

        // Cuentas tipo persona (usar FirstName + LastName)
        if (personRtId != null) {
            testAccounts.add(new Account(
                FirstName = 'Persona', LastName = 'A',
                RecordTypeId = personRtId,
                PersonMobilePhone = '34 612 345 678'
            ));
            testAccounts.add(new Account(
                FirstName = 'Persona', LastName = 'B',
                RecordTypeId = personRtId,
                PersonMobilePhone = '+3434 123 456 789'
            ));
        }

        insert testAccounts;

        // Ejecutar el batch
        Test.startTest();
            BTCAccountPhoneClean batch = new BTCAccountPhoneClean();
            Database.executeBatch(batch, 200);
        Test.stopTest();

        // Reconsultar para verificar
        List<Account> updated = [
            SELECT Id, Name, FirstName, LastName, Phone, PersonMobilePhone 
            FROM Account 
            WHERE Id IN :testAccounts
        ];

        for (Account acc : updated) {
            if (acc.Name == 'Empresa A') {
                System.assertEquals('+34612345678', acc.Phone, 'Empresa A → Teléfono limpio con +34');
            } else if (acc.Name == 'Empresa B') {
                System.assertEquals('+34498765432', acc.Phone, 'Empresa B → Corrige +3434');
            } else if (acc.Name == 'Empresa C') {
                System.assertEquals('+34612345678', acc.Phone, 'Empresa C → Teléfono ya correcto');
            } else if (acc.Name == 'Empresa D') {
                System.assert(acc.Phone.length() <= 12, 'Empresa D → Teléfono truncado a 12');
            } else if (acc.FirstName == 'Persona' && acc.LastName == 'A') {
                System.assertEquals('+34612345678', acc.PersonMobilePhone, 'Persona A → Móvil con +34');
            } else if (acc.FirstName == 'Persona' && acc.LastName == 'B') {
                System.assertEquals('+34412345678', acc.PersonMobilePhone, 'Persona B → Corrige doble +34');
            }
        }
    }
}