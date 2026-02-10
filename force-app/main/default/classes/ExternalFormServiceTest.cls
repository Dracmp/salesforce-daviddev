@isTest
private class ExternalFormServiceTest {
    @testSetup
    static void setup() {
        ///////////////////////////////
        Profile pr = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User ownerUser = new User(
            FirstName = 'CampmanyOwner',
        LastName = 'User',
        Email = 'owner@example.com',
        Alias = 'owner',
        Username = 'Campmanyowner@example.com',
        ProfileId = pr.Id,
        TimeZoneSidKey = 'America/New_York',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US'
            );
        insert ownerUser;

        Account acc = new Account(
            FirstName       = 'Test',
        LastName        = 'Account',
        PersonEmail     = 'testaccount@example.com',
        OwnerId         = ownerUser.Id,
        RecordTypeId    = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('PersonAccount').getRecordTypeId()
            );
        insert acc;        
        
        ///////////////////////////////
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
        new List<Schema.SObjectType> {
            Counter_del2__c.SObjectType,
            Account.SObjectType,
            Product2.SObjectType,
            PricebookEntry.SObjectType,
            Opportunity.SObjectType,
            OpportunityLineItem.SObjectType
        }
        );
        
        Counter_del2__c c = new Counter_del2__c(
            JUB__c  = 1,
        SS__c   = 1,
        LA__c   = 1,
        CI__c   = 1,
        CO__c   = 1,
        CP__c   = 1,
        RO__c   = 1
            );
        
        Account a = new Account(
            FirstName       = 'Peter',
        LastName        = 'Parker',
        PersonBirthdate = System.today().addYears(-33),
        PersonEmail     = 'test1@class.com',
        RecordTypeId    = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
            );
        
        Product2 p = new Product2(
            Name = 'Revisión de oficio'
            );
        
        PricebookEntry e = new PricebookEntry(
            Pricebook2Id = Test.getStandardPricebookId(),
        IsActive = true,
        UnitPrice = 100
            );
        
        Opportunity o = new Opportunity(
            Name                            = 'Test',
        Responsible__c                  = UserInfo.getUserId(),
        RecordTypeId                    = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Valoracion').getRecordTypeId(),
        StageName                       = 'Analysing',
        CloseDate                       = System.today(),
        BuyerPersona__c                 = '01',
        Type                            = 'IP',
        Pricebook2Id                    = Test.getStandardPricebookId()
            );
        
        OpportunityLineItem i = new OpportunityLineItem(
            Quantity = 1,
        UnitPrice = 100
            );
        
        uow.registerNew(c);
        uow.registerNew(a);
        uow.registerNew(p);
        uow.registerNew(e, PricebookEntry.Product2Id, p);
        uow.registerNew(o, Opportunity.AccountId, a);
        uow.registerNew(i, OpportunityLineItem.PriceBookEntryId, e);
        uow.registerRelationship(i, OpportunityLineItem.OpportunityId, o);
        uow.commitWork();
    }    
    
    private class NeutrinoApiServiceMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            res.setBody('{"end_date": "2024-11-13"}');
            return res;
        }
    }    
    
    private class WorkingDaysServiceMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            res.setBody('{"end_date": "2024-11-13"}');
            return res;
        }
    }      
    
    @isTest
    static void testValidateEmail() {
        Test.setMock(HttpCalloutMock.class, new NeutrinoApiServiceMock());
        
        Test.startTest();
        ExternalFormService.validateEmail('foo@bar.com');
        
        Test.stopTest();
    }
    
    @isTest
    static void testValidatePhone() {
        Test.setMock(HttpCalloutMock.class, new NeutrinoApiServiceMock());
        Test.startTest();
        ExternalFormService.validatePhone('600123456');
        Test.stopTest();
    }
    
    @isTest
    static void testAddWorkingDays() {
        Test.setMock(HttpCalloutMock.class, new WorkingDaysServiceMock());
        
        Test.startTest();
        Date calculated = ExternalFormService.addWorkingDays('Barcelona', Date.today(), 5);
        Test.stopTest();
        
    }    
    
    @isTest
    static void getAsesorTest_ValidAccount() {

        Account acc = [
            SELECT Id, OwnerId 
            FROM Account 
            LIMIT 1
        ];
        
        // Obtenemos el Owner
        User accOwner = [
            SELECT Id, FirstName, LastName, Email, Phone
            FROM User
            WHERE Id = :acc.OwnerId
        ];
        
        Test.startTest();

        User asesor = ExternalFormService.getAsesor(acc.Id);
        Test.stopTest();        
      
        System.assertNotEquals(null, asesor, 'Debe retornar un objeto User, no null.');
        System.assertEquals(accOwner.FirstName, asesor.FirstName, 'El FirstName debe coincidir con el Owner de la cuenta.');
        System.assertEquals(accOwner.LastName, asesor.LastName, 'El LastName debe coincidir con el Owner.');
        System.assertEquals(accOwner.Email, asesor.Email, 'El Email debe coincidir con el Owner.');        

        System.assertNotEquals(null, asesor.InBusinessHours__c, 'El campo InBusinessHours__c debe haberse seteado (true o false).');
    }
    
    @isTest
    static void createAccountTest() {
        Test.startTest();
        ExternalFormService.createAccount(new Account(
            FirstName       = 'Peter',
        LastName        = 'Parker',
        PersonBirthdate = System.today().addYears(-33),
        PersonEmail     = 'test1@class.com'
            ));
        Test.stopTest();
    }
    
    @isTest
    static void createAccountTest2() {
        Test.startTest();
        ExternalFormService.createAccount(new Account(
            FirstName       = 'Peter2',
        LastName        = 'Parker2',
        PersonBirthdate = System.today().addYears(-33),
        PersonEmail     = 'test2@class.com'
            ));
        Test.stopTest();
    }
    
    @isTest
    static void utilitiesTest() {
        Test.startTest();
        ExternalFormService.getOpportunityRecordTypes();
        ExternalFormService.isDuplicateUser('mjm@campmanyabogados.com');
        ExternalFormService.getPresentationPlaces();
        ExternalFormService.daysBetween(System.today(), System.today().addMonths(1));
        ExternalFormService.getProvinces();
        Test.stopTest();
    }
    
    @isTest
    static void getAsesorTest() {
        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT Id
            FROM Opportunity
        ]);
        
        Test.startTest();
        ExternalFormService.getAsesor(opportunities[0].Id);
        Test.stopTest();
    }
    
    @isTest
    static void getOpportunityOwnerTest() {
        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT Id, AccountId
            FROM Opportunity
        ]);
        
        Test.startTest();
        ExternalFormService.getOpportunityOwner(opportunities[0], null);
        ExternalFormService.getOpportunityOwner(opportunities[0], 'G1');
        Test.stopTest();
    }
    
    @isTest
    static void testCreateValoracion() {
        Valoracion__c val = new Valoracion__c(
            Name = 'Mi Valoración de Prueba'
            );
        
        Test.startTest();
        Id insertedValId = ExternalFormService.createValoracion(val);
        Test.stopTest();
        
        System.assertNotEquals(null, insertedValId, 'Se debe haber insertado la Valoración.');
        
    }
    
    @isTest
    static void testUpdateValoracion() {
        Valoracion__c val = new Valoracion__c(
            Name = 'Mi Valoración de Prueba'
            );
        insert val;
        val.Name = 'Nuevo Nombre Valoracion';
        
        Test.startTest();
        ExternalFormService.updateValoracion(val);
        Test.stopTest();
        
        Valoracion__c val2 = [
            SELECT Id, Name
            FROM Valoracion__c
            WHERE Id = :val.Id
        ];
        System.assertEquals(
            'Nuevo Nombre Valoracion',
        val2.Name,
        'La valoración debió cambiar el nombre.'
            );
    }
    
    @isTest
    static void testCreateLabour() {
        LaborSituationDetail__c labour = new LaborSituationDetail__c(
            Type__c = 'Alta'
            );
        
        Test.startTest();
        Id labourId = ExternalFormService.createLabour(labour);
        Test.stopTest();
        
        System.assertNotEquals(null, labourId, 'createLabour debe devolver el Id insertado.');
    }
    
    @isTest
    static void testUpdateAccount() {
        Account acc = [SELECT Id, FirstName, LastName FROM Account LIMIT 1];
        acc.FirstName = 'UpdatedName';
        
        Test.startTest();
        ExternalFormService.updateAccount(acc);
        Test.stopTest();
        
        Account updated = [SELECT Id, FirstName FROM Account WHERE Id = :acc.Id];
        System.assertEquals('UpdatedName', updated.FirstName, 'Debe haberse actualizado el FirstName.');
    }
    
    @isTest
    static void testUpsertOpportunity() {
        Account acc = [SELECT Id FROM Account LIMIT 1];        
      
        Opportunity newOppDirect = new Opportunity(
            AccountId = acc.Id,
        BuyerPersona__c = null, 
        Name = 'TestUpsertOppDirect'
            );
        
        Test.startTest();
        Id oppDirectId = ExternalFormService.upsertOpportunity(newOppDirect);
        Test.stopTest();
        
        Opportunity insertedOppDirect = [
            SELECT Id, RecordType.DeveloperName, Name
            FROM Opportunity
            WHERE Id = :oppDirectId
        ];
        System.assertEquals('Direct', insertedOppDirect.RecordType.DeveloperName, 'Debe ser recordtype "Direct".');
    }
    
    @isTest
    static void testUpsertOpportunity2() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Opportunity newOppValor = new Opportunity(
            AccountId = acc.Id,
        BuyerPersona__c = '01',  // algo distinto de null
        Name = 'TestUpsertOppVal'
            );
        
        Test.startTest();
        Id oppValorId = ExternalFormService.upsertOpportunity(newOppValor);
        Test.stopTest();
        
        Opportunity insertedOppValor = [
            SELECT Id, RecordType.DeveloperName, Name
            FROM Opportunity
            WHERE Id = :oppValorId
        ];
        System.assertEquals('Valoracion', insertedOppValor.RecordType.DeveloperName, 'Debe ser recordtype "Valoracion".');
        
    }
    
    @isTest
    static void testGetOpportunityCadences() {
        Test.startTest();
        List<ActionCadenceTracker> emptyCadences = ExternalFormService.getOpportunityCadences(null);
        Test.stopTest();
        System.assertEquals(0, emptyCadences.size(), 'Debe retornar lista vacía si opportunityId es blank.');
    }
    
    static void testGetOpportunityCadences2() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        ActionCadenceTracker act = new ActionCadenceTracker(
            RelatedToId = opp.Id
            );
        insert act;
        
        Test.startTest();
        List<ActionCadenceTracker> cadences = ExternalFormService.getOpportunityCadences(opp.Id);
        Test.stopTest();
        System.assertEquals(1, cadences.size(), 'Debería haber 1 si insertaste uno');
        
    }
    
    @isTest
    static void testInsertOpportunityPremiumProducts() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        Test.startTest();
        ExternalFormService.insertOpportunityPremiumProducts(opp.Id, 'TestPriceId');  // oppId blank
        Test.stopTest();
    }
    
    @isTest
    static void testFireRoundRobin() {
        Opportunity opp = [SELECT Id, OwnerId FROM Opportunity LIMIT 1];
        
        Account a = new Account(Name ='TEst');
        insert a;
        
        opp.AccountId = a.Id;
        update opp;
        
        Test.startTest();
        Id owner1 = ExternalFormService.fireRoundRobin(opp, null); 
        Id owner2 = ExternalFormService.fireRoundRobin(opp, 'G1'); 
        Test.stopTest();
        
        System.assertNotEquals(null, owner1, 'Debe retornar un OwnerId para la Opp en modo ELSE.');
        System.assertNotEquals(null, owner2, 'Debe retornar un OwnerId para la Opp en modo G1.');
    }
    
    @isTest
    static void testUpdateAccountFields() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        Test.startTest();
        ExternalFormService.updateAccountFields(acc.Id, 'Calculadora', 'PreferenciaCall');
        Test.stopTest();
    }

    @isTest
    static void checkAccountTest() {
        Test.startTest();
        ExternalFormService.checkAccount(new Account(
        FirstName       = 'Developer',
        LastName        = 'Test',
        PersonBirthdate = System.today().addYears(-33),
        PersonEmail     = 'testdev@class.com'
            ));
        Test.stopTest();
    }

    @isTest
    static void checkValorationTest() {
        Account acc = [SELECT Id FROM Account WHERE LastName = 'Parker' LIMIT 1];

        Test.startTest();
        ExternalFormService.checkValoration( acc.Id, 'IP' );
        Test.stopTest();
    } 

    @isTest
    static void updateOpportunityValorationTest() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        Valoracion__c val = new Valoracion__c(
            Name = 'Mi Valoración de Prueba'
            );
        insert val;

        Test.startTest();
        ExternalFormService.updateOpportunityValoration( opp.Id, val.Id);
        Test.stopTest();
    } 

}