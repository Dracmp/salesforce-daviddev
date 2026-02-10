@isTest
private class WebValorationControllerTest {

    @testSetup
    static void setup() {
        Profile userProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        List<Opportunity> opportunitys = new List<Opportunity>{
            new Opportunity(
                Name='Test Opportunity',StageName = 'Prospecting',
                CloseDate = Date.today()           
            )
        };
        insert opportunitys;
        List<Lead> leads = new List<Lead>{
            new Lead(
                FirstName='LeadService', LastName='Test1',LeadSource='Calculadora IP',ActualIPGrade__c='IPT',RegimenCotizado__c='Régimen General',BuyerPersona__c='persona_1',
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
        User customerUser = new User(
            Alias = 'custu',
            Email = 'textuserexperience@example.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = userProfile.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'customerusertest@campmanyabogados.com',
            ContactId = accounts[0].PersonContactId,
            LastName = 'Internal'
        );
        insert customerUser;
    }

    @IsTest
    static void testValidateClientInfoByLeadId() {
        Id leadId = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 
        
        Test.startTest();
            Map<String, Object> resultMap = WebValorationController.validateClientInfoByLeadId(leadId, '30062383A');
        Test.stopTest();
        System.assert(resultMap.get('dniInvalid')==null, 'En validateClientInfoByLeadId el dni debe ser valido.');
    }

    @IsTest
    static void testConvertedLead() {
        Id leadId = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 
        
        Test.startTest();
            Map<String, Object> resultMap = WebValorationController.convertedLead(leadId);
        Test.stopTest();
        System.assertEquals(true, resultMap.get('success'), 'En convertedLead se convierte correctanemte el Lead.');
    }

    @IsTest
    static void testCreateValoration() {
        Id leadId = [SELECT Id FROM Lead WHERE FirstName = 'LeadService' LIMIT 1].Id; 
        Id accountId = [SELECT Id FROM Account WHERE FirstName = 'Account1' LIMIT 1].Id; 

        Test.startTest();
            Map<String, Object> resultMap = WebValorationController.createValoration(accountId,leadId,'30062383A');
        Test.stopTest();
        System.assertEquals(true, resultMap.get('success'), 'En testCreateValoration se crea todo OK.');
    }  
   
    @IsTest
    static void testCreateUserAndLoginFromLead() {
        Id valorationId = [SELECT Id FROM Valoracion__c WHERE Name = 'Valoration 1' LIMIT 1].Id; 
        Id accountId    = [SELECT Id FROM Account WHERE FirstName = 'Account1' LIMIT 1].Id; 

        Test.startTest();
        String result = WebValorationController.createUserAndLoginFromLead(accountId, valorationId,'TestPrueba1234');
        Test.stopTest();
    }
}