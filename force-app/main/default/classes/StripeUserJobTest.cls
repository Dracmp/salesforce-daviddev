@IsTest(seeAllData=true)
private class StripeUserJobTest {
        
    private static Profile getPremiumProfile() {
        return [
            SELECT Id, Name
            FROM   Profile
            WHERE  Name = 'Campmany Premium User'
            AND    UserLicense.Name = 'Customer Community'
            LIMIT  1
        ];
    }
    
    private static PermissionSet getS3PermSet() {
        List<PermissionSet> p = [
            SELECT Id
            FROM   PermissionSet
            WHERE  Name = 'S3_Link_User'
            LIMIT  1
        ];
        return p.isEmpty() ? null : p[0];
    }
    
    private static Account createPersonAccount() {
        Id paRT = Schema.SObjectType.Account
            .getRecordTypeInfosByDeveloperName()
            .get('PersonAccount')
            .getRecordTypeId();

        System.assertNotEquals(null, paRT,
            'Se requiere el Record Type PersonAccount para ejecutar estas pruebas');

        Account pa = new Account(
            RecordTypeId = paRT,
            FirstName    = 'Ana',
            LastName     = 'Tester',
            PersonEmail  = 'ana.' + String.valueOf(Math.random()).substring(2,8) + '@test.com',
            StripeId__pc = 'cus_' + String.valueOf(Math.random()).substring(2,8)
        );
        insert pa;
        return pa;
    }
    
    @IsTest
    static void testCreateUser() {
        Account pa = createPersonAccount();
        
        Test.startTest();
        System.enqueueJob(new StripeUserJob(pa.Id, true));
        Test.stopTest();
        
        Profile  premium = getPremiumProfile();
        User u = [
            SELECT IsActive, Username, NEILON__Is_S3_Link_User__c
            FROM   User
            WHERE  Username = :pa.PersonEmail
            AND    ProfileId = :premium.Id
            LIMIT  1
        ];
        System.assertEquals(true,  u.IsActive, 'Debe crearse activo');
        System.assertEquals(true,  u.NEILON__Is_S3_Link_User__c, 'Debe marcar flag S3');
        
        PermissionSet ps = getS3PermSet();
        if (ps != null) {
            Integer psa = [
                SELECT count()
                FROM   PermissionSetAssignment
                WHERE  AssigneeId = :u.Id
                AND    PermissionSetId = :ps.Id
            ];
            System.assertEquals(1, psa, 'Debe asignarse el PS S3_Link_User');
        }
    }

    @IsTest
    static void testCreateUser_UsernameConflictGeneratesAlt() {
        Account pa = createPersonAccount();
        pa = [SELECT Id, PersonContactId, PersonEmail FROM Account WHERE Id = :pa.Id];
        Account other = createPersonAccount();
        other = [SELECT Id, PersonContactId FROM Account WHERE Id = :other.Id];
        System.assertNotEquals(null, other.PersonContactId,
            'La cuenta auxiliar debe tener PersonContactId para crear el usuario conflictivo');

        Profile premium = getPremiumProfile();
        User admin = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND IsActive=true LIMIT 1];

        System.runAs(admin) {
            insert new User(
                Username          = pa.PersonEmail,
                Email             = 'existing+' + String.valueOf(Math.random()).substring(2, 8) + '@test.com',
                FirstName         = 'Existing',
                LastName          = 'User',
                Alias             = 'existusr',
                ContactId         = other.PersonContactId,
                ProfileId         = premium.Id,
                TimeZoneSidKey    = 'Europe/Madrid',
                LocaleSidKey      = 'es_ES',
                EmailEncodingKey  = 'UTF-8',
                LanguageLocaleKey = 'es',
                IsActive          = true
            );
        }

        Test.startTest();
        System.enqueueJob(new StripeUserJob(pa.Id, true));
        Test.stopTest();

        List<User> created = [
            SELECT Username, ContactId
            FROM   User
            WHERE  ContactId = :pa.PersonContactId
        ];
        System.assertEquals(1, created.size(), 'Debe crearse un único usuario para el contacto');
        
    }

    @IsTest
    static void testReactivateUser() {
        Account pa = createPersonAccount();
        pa = [SELECT Id, PersonContactId, FirstName, LastName, PersonEmail
          FROM Account WHERE Id = :pa.Id];
        
        Profile premium = getPremiumProfile();
        User admin = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND IsActive=true LIMIT 1];
        
        User portalU;
        System.runAs(admin){
            portalU = new User(
                Username  = pa.PersonEmail,
            Email     = pa.PersonEmail,
            FirstName = pa.FirstName,
            LastName  = pa.LastName,
            Alias     = 'reacctst',
            ContactId = pa.PersonContactId,  
            ProfileId = premium.Id,
            TimeZoneSidKey   = 'Europe/Madrid',
            LocaleSidKey     = 'es_ES',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey= 'es',
            IsActive = false
                );
            insert portalU;
        }
        
        Test.startTest();
        System.enqueueJob(new StripeUserJob(pa.Id, true));
        Test.stopTest();
        
        portalU = [
            SELECT IsActive, NEILON__Is_S3_Link_User__c
            FROM   User
            WHERE  Id = :portalU.Id
        ];
        System.assertEquals(true, portalU.IsActive);
        System.assertEquals(true, portalU.NEILON__Is_S3_Link_User__c,
            'Al reactivar debe volver a marcar la bandera S3');
    }

    @IsTest
    static void testDeactivateUser() {
        
        Account pa = createPersonAccount();
        
        Test.startTest();
        System.enqueueJob(new StripeUserJob(pa.Id, true));
        System.enqueueJob(new StripeUserJob(pa.Id, false));
        Test.stopTest();

        User portalU = [
            SELECT Id, IsActive, NEILON__Is_S3_Link_User__c
            FROM   User
            WHERE  Username = :pa.PersonEmail
            LIMIT  1
        ];
        System.assertEquals(false, portalU.IsActive,
            'El usuario debe quedar inactivo');

       
    }

	@IsTest
    static void testErrorReportingWhenMissingContact_synchronousExecute() {
        Account business = new Account(Name = 'Empresa sin contacto');
        insert business;

        Integer before = Limits.getEmailInvocations();

        StripeUserJob job = new StripeUserJob(business.Id, true);
        job.execute(null);

        Integer after = Limits.getEmailInvocations();

        System.assertEquals(
            before + 1, after,
            'Debe enviarse una notificación de error por email en la misma transacción'
        );
    }

}