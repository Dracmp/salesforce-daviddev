@isTest
private class Consultation131ControllerTest {

    static Id consultationRecordTypeId;
    static Id testCaseId;

    @TestSetup
    static void setup() {
        consultationRecordTypeId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Consulta_131' AND SObjectType = 'Case' LIMIT 1].Id;
        
        String dateString = String.valueof(Datetime.now()).replace(' ', '').replace(':', '').replace('-', '');
        
        User manager = new User(
            firstname = 'Manager',
            lastName = 'Test',
            email = dateString + 'manager@campmany.com',
            Username = dateString + 'manager@campmany.com',
            EmailEncodingKey = 'ISO-8859-1',
            Alias = 'mgr01',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id
        );
        insert manager;
        
        User user = new User(
            firstname = 'User',
            lastName = 'Test',
            email = dateString + 'user@campmany.com',
            Username = dateString + 'user@campmany.com',
            EmailEncodingKey = 'ISO-8859-1',
            Alias = 'usr01',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            LanguageLocaleKey = 'en_US',
            ManagerId = manager.Id,
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id
        );
        insert user;
        
        System.runAs(user) {
            Case testCase = new Case(
                RecordTypeId = consultationRecordTypeId,
                Subject = 'Consulta de prueba',
                OwnerId = user.Id,
                Consultation__c = 'Consulta de prueba',
                First_Solution__c = 'Solución 1',
                Second_Solution__c = 'Solución 2',
                Third_Solution__c = 'Solución 3',
                Possible_Correct_Option__c = 'Primera'
            );
            insert testCase;
            testCaseId = testCase.Id;
        }
    }

    @isTest
    static void testGetPicklistValues() {
        Test.startTest();
        List<String> picklistValues = Consultation131Controller.getPicklistValues();
        Test.stopTest();

        System.assert(picklistValues != null && !picklistValues.isEmpty(), 'Expected picklist values to be non-null and non-empty');
    }

    @isTest
    static void testCreateCase() {
        Consultation131Controller.Consultation131DTO dto = new Consultation131Controller.Consultation131DTO();
        dto.consulta = 'Consulta de prueba 2';
        dto.solucion1 = 'Solución 1';
        dto.solucion2 = 'Solución 2';
        dto.solucion3 = 'Solución 3';
        dto.posibleSolucion = 'Primera';
        Id currentUserId = [SELECT Id FROM User WHERE firstname = 'User' LIMIT 1].Id;
    
        Test.startTest();
        Map<String, Object> result = Consultation131Controller.createCase(dto, currentUserId);
        Test.stopTest();
    
        System.assert(result.containsKey('success') && (Boolean)result.get('success'), 'Expected success to be true');
    
        List<Case> cases = [SELECT Id, Consultation__c FROM Case WHERE Subject LIKE '%Consulta 1-3-1 -%' LIMIT 1];
        System.assert(!cases.isEmpty(), 'Expected a case to be created with the specified consultation');
    }

    @isTest
    static void testUpdateCaseSolution() {
        
        Case testCase2 = new Case(
            Subject = 'Consulta de prueba',
            Consultation__c = 'Consulta de prueba',
            First_Solution__c = 'Solución 1',
            Second_Solution__c = 'Solución 2',
            Third_Solution__c = 'Solución 3',
            Possible_Correct_Option__c = 'Primera'
        );
        insert testCase2;
        Id testCase2Id = testCase2.Id;

        String solucionCorrecta = 'Solución correcta';
        String solucionPicklistOptionCorrecta = 'Primera';

        Test.startTest();
        Map<String, Object> result = Consultation131Controller.updateCaseSolution(testCase2Id, solucionCorrecta, solucionPicklistOptionCorrecta, 3);
        Test.stopTest();

        System.assert(result.containsKey('success') && (Boolean)result.get('success'), 'Expected success to be true');

    }

    @isTest
    static void testUpdateCaseResponsible() {

        Case testCase2 = new Case(
            Subject = 'Consulta de prueba',
            Consultation__c = 'Consulta de prueba',
            First_Solution__c = 'Solución 1',
            Second_Solution__c = 'Solución 2',
            Third_Solution__c = 'Solución 3',
            Possible_Correct_Option__c = 'Primera'
        );
        insert testCase2;
        Id testCase2Id = testCase2.Id;
        
        User responsable = [SELECT Id FROM User WHERE firstname = 'manager' LIMIT 1];
        Test.startTest();
        Map<String, Object> result = Consultation131Controller.updateCaseResponsible(testCase2Id, responsable.Id);
        Test.stopTest();

        System.assert(result.containsKey('success') && (Boolean)result.get('success'), 'Expected success to be true');

    }

    @isTest
    static void testCloseConsultation() {

        Case testCase2 = new Case(
            Subject = 'Consulta de prueba',
            Consultation__c = 'Consulta de prueba',
            First_Solution__c = 'Solución 1',
            Second_Solution__c = 'Solución 2',
            Third_Solution__c = 'Solución 3',
            Possible_Correct_Option__c = 'Primera'
        );
        insert testCase2;
        Id testCase2Id = testCase2.Id;

        Test.startTest();
        Map<String, Object> result = Consultation131Controller.closeConsultation(testCase2Id,3,'test');
        Test.stopTest();

        System.assert(result.containsKey('success') && (Boolean)result.get('success'), 'Expected success to be true');

    }

    @isTest
    static void testCloseNullConsultationCase() {

       Case testCase2 = new Case(
           Subject = 'Consulta de prueba',
           Consultation__c = 'Consulta de prueba',
           First_Solution__c = 'Solución 1',
           Second_Solution__c = 'Solución 2',
           Third_Solution__c = 'Solución 3',
           Possible_Correct_Option__c = 'Primera'
        );
        insert testCase2;
        Id testCase2Id = testCase2.Id;

        Test.startTest();
        Map<String, Object> result = Consultation131Controller.closeNullConsultation(testCase2Id,'test');
        Test.stopTest();

        System.assert(result.containsKey('success') && (Boolean)result.get('success'), 'Expected success to be true');
    }

    @IsTest
    static void testCreateKnowledgeArticle() {
        String title = 'Test Title';
        String consulta = 'Test Consulta';
        String solucion = 'Test Solución';
        
        Test.startTest();
        Map<String, Object> result = Consultation131Controller.createKnowledgeArticle(title, consulta, solucion);
        Test.stopTest();

        System.assert(result.containsKey('success') && (Boolean)result.get('success'), 'Expected success to be true');

    }
}