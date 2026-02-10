@IsTest
private class CaseService2Test {

    @TestSetup
    static void setup() {
        Id consultationRecordTypeId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Consulta_131' AND SObjectType = 'Case' LIMIT 1].Id;
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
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

        User newUser = new User(
            firstname = 'NewUser',
            lastName = 'Test',
            email = dateString + 'newuser@campmany.com',
            Username = dateString + 'newuser@campmany.com',
            EmailEncodingKey = 'ISO-8859-1',
            Alias = 'nusr1',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            ProfileId = profile.Id,
            LanguageLocaleKey = 'en_US',
            IsActive = true
        );
        insert newUser;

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
    }

    @IsTest
    static void testCreateConsultation131Case() {
        Id currentUserId = [SELECT Id FROM User WHERE firstname = 'User' LIMIT 1].Id;
        Case newCase = new Case(
            Subject = 'Test Consulta',
            Consultation__c = 'Test Consulta',
            First_Solution__c = 'Test Solucion 1',
            Second_Solution__c = 'Test Solucion 2',
            Third_Solution__c = 'Test Solucion 3',
            Possible_Correct_Option__c = 'Primera'
        );

        Test.startTest();
        Map<String, Object> result = new CaseService2.CaseService2Impl().createConsultation131Case(newCase, currentUserId);
        Test.stopTest();

        System.assertEquals(true, result.get('success'));
    }

    @IsTest
    static void testUpdateConsultation131Case() {
        Id caseId = [SELECT Id FROM Case WHERE Subject LIKE '%Consulta de prueba%' LIMIT 1].Id;
        String newSolucionCorrecta = 'Updated Solucion';
        String newSolucionPicklist = 'Primera';
        Integer rating = 5;

        Test.startTest();
        Map<String, Object> updateResult = new CaseService2.CaseService2Impl().updateConsultation131Case(caseId, newSolucionCorrecta, newSolucionPicklist, rating);
        Test.stopTest();

        System.assertEquals(true, updateResult.get('success'));
    }

    @IsTest
    static void testUpdateResponsibleConsultation131Case() {
        Id caseId = [SELECT Id FROM Case WHERE Subject LIKE '%Consulta de prueba%' LIMIT 1].Id;
        Id newUserId = [SELECT Id FROM User WHERE firstname = 'NewUser' LIMIT 1].Id;

        Test.startTest();
        Map<String, Object> updateResult = new CaseService2.CaseService2Impl().updateResponsibleConsultation131Case(caseId, newUserId);
        Test.stopTest();

        System.assertEquals(true, updateResult.get('success'));
    }

    @IsTest
    static void testCloseConsultation131Case() {
        Id caseId = [SELECT Id FROM Case WHERE Subject LIKE '%Consulta de prueba%' LIMIT 1].Id;
        Integer rating = 5;
        String caseCommentBody = 'Closing comment for test case.';

        Test.startTest();
        Map<String, Object> closeResult = new CaseService2.CaseService2Impl().closeConsultation131Case(caseId, rating, caseCommentBody);
        Test.stopTest();

        System.assertEquals(true, closeResult.get('success'));
    }

    @IsTest
    static void testCreateAndSendNotificationNullConsultation() {
        Id caseId = [SELECT Id FROM Case WHERE Subject LIKE '%Consulta de prueba%' LIMIT 1].Id;
        Integer rating = 0;
        String caseCommentBody = 'Closing comment for test case.';

        Test.startTest();
        Map<String, Object> closeResult = new CaseService2.CaseService2Impl().closeConsultation131Case(caseId, rating, caseCommentBody);
        Test.stopTest();

        System.assertEquals(true, closeResult.get('success'));
    }
}