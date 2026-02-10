@isTest
public class ValMainFlowControllerTest {

    private static Account createAccountAndContact() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Contact con = new Contact(
            FirstName = 'Max',
            LastName = 'Verstappen',
            Email = 'max@example.com',
            AccountId = acc.Id
        );
        insert con;

        return acc;
    }

    private static Opportunity createOpportunity(Id accId) {
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            AccountId = accId
        );
        insert opp;
        return opp;
    }

    private static Valoracion__c createValoracion(Id oppId) {
        Valoracion__c val = new Valoracion__c(
            Opportunity__c = oppId,
            BuyerPersona__c = 'persona_1',
            Intention__c = 'IPA'  // Asegúrate de que es un valor válido en picklist
        );
        insert val;
        return val;
    }

    @isTest static void testGetBuyerPersona() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);

        Test.startTest();
        String result = ValMainFlowController.getBuyerPersona(val.Id);
        Test.stopTest();

        System.assertEquals('persona_1', result);
    }

    @isTest static void testGetAccountData() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);

        Test.startTest();
        Account result = ValMainFlowController.getAccountData(val.Id);
        Test.stopTest();

        System.assertEquals(acc.Id, result.Id);
    }

    @isTest static void testGetIntention() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);

        Test.startTest();
        String result = ValMainFlowController.getIntention(val.Id);
        Test.stopTest();

        System.assertEquals('IPA', result);
    }

    @isTest static void testGetPensionForValoracion_Positive() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);

        Pension__c pension = new Pension__c(Valoracion__c = val.Id, Base_Reguladora__c = 999);
        insert pension;

        Test.startTest();
        Pension__c result = ValMainFlowController.getPensionForValoracion(val.Id);
        Test.stopTest();

        System.assertNotEquals(null, result);
    }

  @isTest static void testGetPensionForValoracion_Null() {
    Id fakeValId = Id.valueOf('a18000000000000AAA'); // 18-char fake Id for object with prefix a18 (Pension__c)
    
    Test.startTest();
    Pension__c result = ValMainFlowController.getPensionForValoracion(fakeValId);
    Test.stopTest();

    System.assertEquals(null, result);
}

    @isTest static void testGetLaborSituationDetailForValoracion_Positive() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);

        LaborSituationDetail__c detail = new LaborSituationDetail__c(
            Valoracion__c = val.Id,
            Type__c = 'Baja médica',
            InitialDate__c = Date.today()
        );
        insert detail;

        Test.startTest();
        LaborSituationDetail__c result = ValMainFlowController.getLaborSituationDetailForValoracion(val.Id);
        Test.stopTest();

        System.assertNotEquals(null, result);
    }

  @isTest static void testGetLaborSituationDetailForValoracion_Null() {
    Id fakeValId = Id.valueOf('a18000000000000AAA'); // 18-char fake Id for object with prefix a18
    Test.startTest();
    LaborSituationDetail__c result = ValMainFlowController.getLaborSituationDetailForValoracion(fakeValId);
    Test.stopTest();
    System.assertEquals(null, result);
}

    @isTest static void testGetAttachmentsByBuyerPersona() {
        Account acc = createAccountAndContact();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id);

        Test.startTest();
        List<ValAttachmentFile> result = ValMainFlowController.getAttachmentsByBuyerPersona(val.Id);
        Test.stopTest();

        System.assertNotEquals(null, result);
    }

    @isTest static void testGetUserValoracion_Positive() {
        // Crear Account y Contact
        Account acc = new Account(Name = 'Cuenta Test');
        insert acc;

        Contact c = new Contact(
            FirstName = 'Ana',
            LastName = 'Test',
            Email = 'ana@test.com',
            AccountId = acc.Id
        );
        insert c;

        // Crear User con ese Contact
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Campmany Valoraciones User' LIMIT 1];

        User u = new User(
            Username = 'user.' + System.currentTimeMillis() + '@example.com',
            FirstName = 'Ana',
            LastName = 'Test',
            Email = 'ana@example.com',
            Alias = 'anauser',
            ProfileId = p.Id,
            TimeZoneSidKey = 'Europe/Madrid',
            LocaleSidKey = 'es_ES',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'es',
            ContactId = c.Id
        );
        insert u;

        // Crear oportunidad y valoración
        Opportunity opp = new Opportunity(
            Name = 'Oportunidad Test',
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            AccountId = acc.Id
        );
        insert opp;

        Valoracion__c val = new Valoracion__c(
            Opportunity__c = opp.Id,
            BuyerPersona__c = 'persona_1',
            Intention__c = 'IPA'
        );
        insert val;

        // Ejecutar como ese usuario
        Test.startTest();
        System.runAs(u) {
            Id valoracionId = ValMainFlowController.getUserValoracion();
            System.assertEquals(val.Id, valoracionId);
        }
        Test.stopTest();
    }
   
@isTest static void testGetValoracionData_FullFields() {
    Account acc = createAccountAndContact();
    Opportunity opp = createOpportunity(acc.Id);

    // Create a user who will own the Valoracion__c record
    Profile p = [SELECT Id FROM Profile WHERE Name = 'Campmany Valoraciones User' LIMIT 1];
    User u = new User(
        Username = 'owneruser.' + System.currentTimeMillis() + '@test.com',
        FirstName = 'Laura',
        LastName = 'Campmany',
        Email = 'laura@test.com',
        Alias = 'lcmpny',
        ProfileId = p.Id,
        TimeZoneSidKey = 'Europe/Madrid',
        LocaleSidKey = 'es_ES',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'es',
        ContactId = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1].Id
    );
    insert u;

    Valoracion__c val;

    System.runAs(u) {
        val = new Valoracion__c(
            Opportunity__c = opp.Id,
            BuyerPersona__c = 'persona_1',
            Intention__c = 'IPA',
            PersonalVal__c = true,
            LegalVal__c = true,
            MedicalVal__c = true,
            Stage__c = 'Resultado',
            ValorationViability__c = 'Viable',
            ResultsBenefits__c = 'Texto de prueba beneficios',
            ResultsExplanation__c = 'Texto de prueba explicación',
            ResultsMessage__c = 'Texto de prueba mensaje',
            ResultsNextSteps__c = 'Texto de prueba pasos',
            ExpectedPension__c = 1234.56,
            ExpectedGrade__c = 'Absoluta'
        );
        insert val;
    }

    Test.startTest();
    Valoracion__c result = ValMainFlowController.getValoracionData(val.Id);
    Test.stopTest();

    System.assertEquals('Viable', result.ValorationViability__c);
    System.assertEquals(1234.56, result.ExpectedPension__c);
    System.assertEquals('Absoluta', result.ExpectedGrade__c);
    System.assertNotEquals(null, result.Owner.Name);
    System.assertEquals('Laura Campmany', result.Owner.Name);
}

@isTest
static void testGetValoracionData_ErrorPath() {
    Test.startTest();
    try {
        ValMainFlowController.getValoracionData(null);
        System.assert(false, 'Expected AuraHandledException was not thrown');
    } catch (AuraHandledException e) {
        String actualMessage = e.getMessage();
        System.debug('⚠️ AuraHandledException caught with message: ' + actualMessage);

        // Accept either the expected custom message or Salesforce's masked fallback
        Boolean isExpected = actualMessage.contains('ID nulo') || actualMessage == 'Script-thrown exception';
        System.assert(isExpected, 'Unexpected exception message: ' + actualMessage);
    }
    Test.stopTest();
}

@isTest
static void testGetValoracionData_SOQLFailure() {
    // Setup: Insert then delete a Valoracion__c record to get a valid but missing ID
    Account acc = new Account(Name = 'Test Account');
    insert acc;

    Opportunity opp = new Opportunity(
        Name = 'Test Opportunity',
        StageName = 'Prospecting',
        CloseDate = Date.today(),
        AccountId = acc.Id
    );
    insert opp;

    Valoracion__c val = new Valoracion__c(
        Opportunity__c = opp.Id,
        BuyerPersona__c = 'persona_1',
        Intention__c = 'IPA'
    );
    insert val;
    Id deletedId = val.Id;
    delete val;

    Test.startTest();
    Boolean caught = false;
    try {
        ValMainFlowController.getValoracionData(deletedId);
    } catch (AuraHandledException e) {
        caught = true;
    }
    Test.stopTest();

    System.assert(caught, 'Expected AuraHandledException was not thrown');
}
}