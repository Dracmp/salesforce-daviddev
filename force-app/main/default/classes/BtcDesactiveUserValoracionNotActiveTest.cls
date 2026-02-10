@IsTest
private class BtcDesactiveUserValoracionNotActiveTest {

    // Método de utilidad para crear un usuario con un perfil y contacto específicos.
    // Se evita asignar campos innecesarios para reducir carga en los tests.
    private static User createUserWithProfile(Id profileId, Id contactId) {
        User u = new User();
        u.Alias = 'tusr';
        u.Email = 'tusr@test.com';
        u.EmailEncodingKey = 'UTF-8';
        u.LastName = 'Test';
        u.LanguageLocaleKey = 'es';
        u.LocaleSidKey = 'es_ES';
        u.TimeZoneSidKey = 'Europe/Paris';
        u.Username = 'usr' + String.valueOf(Crypto.getRandomLong()) + '@test.com';
        u.ProfileId = profileId;
        u.ContactId = contactId;
        // u.IsActive = true; // No es necesario, es true por defecto
        return u;
    }

    // ----------------------------------------------------------------------
    // Prueba: el usuario debe desactivarse cuando todas sus oportunidades
    // están cerradas y son anteriores a 15 días.
    //
    // Este test valida la rama positiva del proceso:
    // - El usuario es elegible (perfil correcto + contacto asociado)
    // - Todas las oportunidades están cerradas y superan la antigüedad mínima
    // - El batch debe desactivar al usuario
    // ----------------------------------------------------------------------
    @IsTest
static void testBatchDeactivatesOldClosedOpps() {

    // Obtener un usuario System Administrator para aislar el DML.
    User adminUser = [
        SELECT Id
        FROM User
        WHERE IsActive = TRUE AND Profile.Name = 'System Administrator'
        LIMIT 1
    ];

    Id valUserProfileId;
    Id oppRtId;
    User u;
    Account acc;
    Contact con;
    
    System.runAs(adminUser) { // **Mantener en runAs para aislamiento**

        // Crear cuenta y contacto asociados al usuario, aislado de triggers/flujos
        acc = new Account(Name = 'ACC1');
        insert acc;

        con = new Contact(
            LastName = 'CON1',
            AccountId = acc.Id
        );
        insert con;

        // Obtener IDs (esta parte se ejecuta, asumiendo que los RecordTypes existen)
        oppRtId = Schema.SObjectType.Opportunity
            .getRecordTypeInfosByDeveloperName()
            .get('Valoracion')
            .getRecordTypeId();

        valUserProfileId = [
            SELECT Id
            FROM Profile
            WHERE Name = 'Campmany Valoraciones User'
            LIMIT 1
        ].Id;

        // Crear usuario con dicho perfil
        u = createUserWithProfile(valUserProfileId, con.Id);
        insert u;

        // Crear oportunidad con la fecha deseada (que será sobreescrita al insert)
        Date intendedOldDate = Date.today().addDays(-20); // 2025-11-11

        Opportunity oldOpp = new Opportunity(
            Name = 'Old Closed Opp',
            StageName = 'Closed Won',
            CloseDate = intendedOldDate, // Este valor es sobreescrito por el trigger/flow
            RecordTypeId = oppRtId,
            AccountId = acc.Id
        );
        insert oldOpp;

        // **CORRECCIÓN CLAVE:**
        // El trigger sobrescribió CloseDate a Date.today().
        // Re-actualizamos la fecha para asegurar que sea la fecha antigua que deseamos
        // para que el Batch la evalúe correctamente.
        oldOpp.CloseDate = intendedOldDate;
        update oldOpp; // Esta actualización fuerza el valor correcto en el registro.
    } // Fin de System.runAs

    // Configurar batch en modo test + aislamiento
    BtcDesactiveUserValoracionNotActive batch = new BtcDesactiveUserValoracionNotActive();
    batch.testMode = true;
    batch.testUserIds.add(u.Id);
    batch.overrideToday = Date.today();

    Test.startTest();
    Database.executeBatch(batch, 200);
    Test.stopTest();

    // Recargar usuario
    User updated = [
        SELECT Id, IsActive
        FROM User
        WHERE Id = :u.Id
    ];

    System.assertEquals(
        false,
        updated.IsActive,
        'El usuario debe desactivarse porque todas sus oportunidades están cerradas y son antiguas.'
    );
}

    // ---

    // ----------------------------------------------------------------------
    // Prueba: si existe una oportunidad cerrada pero demasiado reciente,
    // el usuario no debe ser desactivado.
    //
    // En este escenario:
    // - La oportunidad cumple el RecordType
    // - Está cerrada, pero no supera el umbral de días
    // - Debe impedir la desactivación del usuario
    // ----------------------------------------------------------------------
    @IsTest
    static void testBatchDoesNotDeactivateIfClosedTooRecent() {

        User adminUser = [
            SELECT Id
            FROM User
            WHERE IsActive = TRUE AND Profile.Name = 'System Administrator'
            LIMIT 1
        ];

        Id valUserProfileId;
        Id oppRtId;
        User u;
        Account acc;
        Contact con;
        
        System.runAs(adminUser) {

            acc = new Account(Name = 'ACC2');
            insert acc;

            con = new Contact(
                LastName = 'CON2',
                AccountId = acc.Id
            );
            insert con;

            oppRtId = Schema.SObjectType.Opportunity
                .getRecordTypeInfosByDeveloperName()
                .get('Valoracion')
                .getRecordTypeId();

            valUserProfileId = [
                SELECT Id
                FROM Profile
                WHERE Name = 'Campmany Valoraciones User'
                LIMIT 1
            ].Id;

            u = createUserWithProfile(valUserProfileId, con.Id);
            insert u;

            // Oportunidad cerrada recientemente → debe bloquear desactivación
            Opportunity recentOpp = new Opportunity(
                Name = 'Recent Closed Opp',
                StageName = 'Closed Won',
                CloseDate = Date.today().addDays(-5),
                RecordTypeId = oppRtId,
                AccountId = acc.Id
            );
            insert recentOpp;
        }

        BtcDesactiveUserValoracionNotActive batch = new BtcDesactiveUserValoracionNotActive();
        batch.testMode = true;
        batch.testUserIds.add(u.Id);
        batch.overrideToday = Date.today();

        Test.startTest();
        Database.executeBatch(batch, 200);
        Test.stopTest();

        User updated = [
            SELECT Id, IsActive
            FROM User
            WHERE Id = :u.Id
        ];

        System.assertEquals(
            true,
            updated.IsActive,
            'El usuario no debe desactivarse porque la oportunidad cerrada es demasiado reciente.'
        );
    }

    // ---

    // ----------------------------------------------------------------------
    // Prueba: si existe al menos una oportunidad abierta, el usuario no puede
    // ser desactivado, independientemente del resto de oportunidades.
    //
    // Este test valida la rama de bloqueo por oportunidad abierta.
    // ----------------------------------------------------------------------
    @IsTest
    static void testBatchDoesNotDeactivateIfOpenOppExists() {

        User adminUser = [
            SELECT Id
            FROM User
            WHERE IsActive = TRUE AND Profile.Name = 'System Administrator'
            LIMIT 1
        ];

        Id valUserProfileId;
        Id oppRtId;
        User u;
        Account acc;
        Contact con;
        
        System.runAs(adminUser) {
            acc = new Account(Name = 'ACC3');
            insert acc;

            con = new Contact(
                LastName = 'CON3',
                AccountId = acc.Id
            );
            insert con;

            oppRtId = Schema.SObjectType.Opportunity
                .getRecordTypeInfosByDeveloperName()
                .get('Valoracion')
                .getRecordTypeId();

            valUserProfileId = [
                SELECT Id
                FROM Profile
                WHERE Name = 'Campmany Valoraciones User'
                LIMIT 1
            ].Id;

            u = createUserWithProfile(valUserProfileId, con.Id);
            insert u;

            // Oportunidad abierta → bloqueo total de desactivación
            Opportunity openOpp = new Opportunity(
                Name = 'Open Opp',
                StageName = 'Open',
                CloseDate = Date.today().addDays(+10),
                RecordTypeId = oppRtId,
                AccountId = acc.Id
            );
            insert openOpp;
        }

        BtcDesactiveUserValoracionNotActive batch = new BtcDesactiveUserValoracionNotActive();
        batch.testMode = true;
        batch.testUserIds.add(u.Id);
        batch.overrideToday = Date.today();

        Test.startTest();
        Database.executeBatch(batch, 200);
        Test.stopTest();

        User updated = [
            SELECT Id, IsActive
            FROM User
            WHERE Id = :u.Id
        ];

        System.assertEquals(
            true,
            updated.IsActive,
            'El usuario no debe desactivarse porque existe una oportunidad abierta.'
        );
    }
}