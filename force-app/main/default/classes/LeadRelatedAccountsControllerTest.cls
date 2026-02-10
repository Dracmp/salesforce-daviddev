@IsTest
private class LeadRelatedAccountsControllerTest {
    private static Id getPersonAccountRT() {
        return [SELECT Id FROM RecordType WHERE SObjectType='Account' AND IsPersonType=true LIMIT 1].Id;
    }

    @IsTest
    static void testFindRelatedAccounts_byPhone() {
        Lead l = new Lead(
            LastName = 'Prueba Teléfono',
            Phone = '+34645648877',
            Status = 'New'
        );
        insert l;

        Account a1 = new Account(
            RecordTypeId = getPersonAccountRT(),
            LastName = 'Cuenta Telefónica',
            PersonEmail = 'telefono@ejemplo.com',
            PersonMobilePhone = '+34645648877'
        );
        insert a1;

        Opportunity o1 = new Opportunity(
            Name = 'Oportunidad Telefónica',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10),
            AccountId = a1.Id
        );
        insert o1;

        Test.startTest();
        List<LeadRelatedAccountsController.AccountDTO> out =
            LeadRelatedAccountsController.findRelatedAccounts(l.Id);
        Test.stopTest();

        System.assertEquals(1, out.size(), 'Debe devolver una cuenta coincidente');
        System.assertEquals('phone', out[0].matchType, 'Debe coincidir por teléfono');
        System.assertEquals(1, out[0].opportunities.size());
    }

    @IsTest
    static void testFindRelatedAccounts_byEmail() {
        Lead l = new Lead(
            LastName = 'Prueba Email',
            Company = 'Test',
            Email = 'cliente@ejemplo.com',
            Status = 'New'
        );
        insert l;

        Account a1 = new Account(
            RecordTypeId = getPersonAccountRT(),
            LastName = 'Cuenta Email',
            PersonEmail = 'cliente@ejemplo.com',
            PersonMobilePhone = '+34911111111'
        );
        insert a1;

        Test.startTest();
        List<LeadRelatedAccountsController.AccountDTO> out =
            LeadRelatedAccountsController.findRelatedAccounts(l.Id);
        Test.stopTest();

        System.assertEquals(1, out.size(), 'Debe devolver una cuenta coincidente');
        System.assertEquals('email', out[0].matchType, 'Debe coincidir por email');
    }

    @IsTest
    static void testFindRelatedAccounts_noMatch() {
        Lead l = new Lead(
            LastName = 'Sin Coincidencia',
            Phone = '+34111222333',
            Email = 'nomatch@ejemplo.com',
            Status = 'New'
        );
        insert l;

        Account a1 = new Account(
            RecordTypeId = getPersonAccountRT(),
            LastName = 'Otra Cuenta',
            PersonEmail = 'otro@ejemplo.com',
            PersonMobilePhone = '+34987654321'
        );
        insert a1;

        Test.startTest();
        List<LeadRelatedAccountsController.AccountDTO> out =
            LeadRelatedAccountsController.findRelatedAccounts(l.Id);
        Test.stopTest();

        System.assertEquals(0, out.size(), 'No debería haber coincidencias');
    }

    @IsTest
static void testFindRelatedAccounts_withMoreThanThreeOpportunities() {
    // Arrange
    Lead l = new Lead(
        LastName = 'Prueba 4 Opps',
        Phone = '+34987651234',
        Status = 'New'
    );
    insert l;

    Account a = new Account(
        RecordTypeId = getPersonAccountRT(),
        LastName = 'Cuenta 4 Opps',
        PersonEmail = 'cuenta4opps@ejemplo.com',
        PersonMobilePhone = '+34987651234'
    );
    insert a;

    // Create 4 opportunities so oppListUrl should be generated
    List<Opportunity> opps = new List<Opportunity>();
    for (Integer i = 0; i < 4; i++) {
        opps.add(new Opportunity(
            Name = 'Opp ' + i,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(i + 1),
            AccountId = a.Id
        ));
    }
    insert opps;

    // Act
    Test.startTest();
    List<LeadRelatedAccountsController.AccountDTO> result =
        LeadRelatedAccountsController.findRelatedAccounts(l.Id);
    Test.stopTest();

    // Assert
    System.assertEquals(1, result.size(), 'Should find one matching account');
    LeadRelatedAccountsController.AccountDTO dto = result[0];

    System.assertEquals('phone', dto.matchType, 'Should match by phone');
    System.assertEquals(3, dto.opportunities.size(),
        'Only 3 most recent opps should be returned');
    System.assert(dto.totalOpportunities > 3,
        'Total opportunities should reflect all 4');
    System.assertNotEquals(null, dto.oppListUrl,
        'oppListUrl should be populated when total > 3');
    System.assert(dto.oppListUrl.contains('/lightning/cmp/force__dynamicRelatedListViewAll'),
        'URL should follow the dynamic related list format');
}
}