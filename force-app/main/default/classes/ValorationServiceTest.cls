@isTest
private class ValorationServiceTest {
    private static ValorationService.ValorationServiceInterface valorationService = new ValorationService.ValorationServiceImpl();

    @testSetup
    static void setup() {   
        List<Opportunity> opportunitys = new List<Opportunity>{
            new Opportunity(
                Name='Test Opportunity',StageName = 'Prospecting',
                CloseDate = Date.today()           
            )
        };
        insert opportunitys;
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
                Phone='111111111',
                DNI__pc = '56477102G',
                Province__pc='08', 
                RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                                .get('PersonAccount').getRecordTypeId()
            )
        };
        insert accounts;
        List<Valoracion__c> valoraciones = new List<Valoracion__c>{
            new Valoracion__c(Name = 'Valoration 1')
        };
        insert valoraciones;
    }
    
    @isTest
    static void testCreateValoration() {
        Valoracion__c valoration = new Valoracion__c(
            Name = 'Test'
            );
        Map<String, Object> result = null;
        
        
        Test.startTest();
        result = valorationService.createValorationFromForm(valoration);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'El método debe ejecutarse con éxito.');
    }
    
    @isTest
    static void testCreateValoration_Error() {
        Valoracion__c valoration = new Valoracion__c(
            Name = 'Test'
            );
        Map<String, Object> result = null;
        
        
        Test.startTest();
        result = valorationService.createValorationFromForm(valoration);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'El método debe ejecutarse con éxito.');
    }
    
    @IsTest
    static void testValorationRoundRobinG() {
        List<Valoracion__c> valoraciones = new List<Valoracion__c>{
            new Valoracion__c(Name = 'Valoration 1'),
            new Valoracion__c(Name = 'Valoration 2')
        };
        insert valoraciones;
        
        List<User> testUsers = new List<User>{
            new User(
                FirstName = 'User',
            LastName = 'One',
            Email = 'user1@campmanyabogados.com',
            Alias = 'userone',
            Username = 'userone@campmanyabogados.com',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            Division = 'G',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            Working_on_Valoration__c = false
                ),
            new User(
                FirstName = 'User',
            LastName = 'Two',
            Email = 'user2@campmanyabogados.com',
            Alias = 'usertwo',
            Division = 'G',
            Username = 'usertwo@campmanyabogados.com',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
                )
        };
        insert testUsers;
        
        for (User user : testUsers) {
            user.Working_on_Valoration__c = false;
        }
        update testUsers;
        
        Test.startTest();
        valorationService.valorationRoundRobin(valoraciones);
        Test.stopTest();
    }

    @IsTest
    static void testUpdateValoration(){
        Valoracion__c valoration = [SELECT Id FROM Valoracion__c WHERE Name = 'Valoration 1' LIMIT 1]; 
        valoration.Stage__c  = 'Usuario Registrado';
        
        Test.startTest(); 
        valorationService.updateValoration(valoration);
        Test.stopTest();
    }

    @isTest
    static void testGetValorationUrl() {
        Valoracion__c val = [SELECT Id FROM Valoracion__c WHERE Name = 'Valoration 1' LIMIT 1];

        PageReference pr = new PageReference('https://miempresa.sandbox.lightning.force.com/');
        Test.setCurrentPageReference(pr);
        
        Test.startTest();
            Map<String, Object> result = valorationService.getValorationUrl(val.Id);
        Test.stopTest();
        
        System.assertEquals(true, result.containsKey('success'), 'Get URL Debe contener clave "success".');
    }
}