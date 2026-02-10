/**
 * @description Test class for GoogleDocsFieldValuesREST endpoint
 * Tests the functionality of extracting field values for n8n integration
 */
@isTest
public class GoogleDocsFieldValuesRESTTest {

    @testSetup
    static void setupTestData() {
        // Create Counter_del2__c org defaults (required by CaseRecord trigger)
        Counter_del2__c counter = Counter_del2__c.getOrgDefaults();
        counter.JUB__c = 1;
        counter.SS__c = 1;
        counter.LA__c = 1;
        counter.CI__c = 1;
        counter.CO__c = 1;
        counter.CP__c = 1;
        counter.RO__c = 1;
        upsert counter;

        // Create PersonAccount
        Account personAccount = new Account(
            FirstName = 'John',
            LastName = 'Doe',
            PersonBirthdate = System.today().addYears(-35),
            PersonEmail = 'john.doe@test.com',
            Phone = '+34912345678',
            BuyerPersona__pc = 'persona_1',
            Province__pc = 'Madrid',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                .get('PersonAccount')
                .getRecordTypeId()
        );
        insert personAccount;

        // Create Contact
        Contact contact = new Contact(
            FirstName = 'Jane',
            LastName = 'Smith',
            Email = 'jane.smith@test.com',
            Phone = '+34987654321',
            MailingCity = 'Barcelona',
            MailingCountry = 'España'
        );
        insert contact;

        // Create CaseRecord__c
        CaseRecord__c caseRecord = new CaseRecord__c(
            Name__c = 'EXP-001',
            PersonAccount__c = contact.Id,
            Cliente__c = personAccount.Id,
            Description__c = 'Test expediente for GoogleDocs integration',
            RecordTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName()
                .get('CivilOrdinary')
                .getRecordTypeId()
        );
        insert caseRecord;
    }

    private static Map<String, Object> callRestEndpoint(GoogleDocsFieldValuesREST.FieldValuesRequest req) {
        RestRequest restRequest = new RestRequest();
        restRequest.requestBody = Blob.valueOf(JSON.serialize(req));
        RestContext.request = restRequest;
        RestContext.response = new RestResponse();

        GoogleDocsFieldValuesREST.getFieldValues();

        String responseBody = RestContext.response.responseBody.toString();
        return (Map<String, Object>) JSON.deserializeUntyped(responseBody);
    }

    // Validation Tests
    @isTest
    static void testMissingRecordId() {
        Test.startTest();
        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Name}}', 'CaseRecord__c', 'Name__c', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(false, response.get('success'));
        System.assert(String.valueOf(response.get('errorMessage')).contains('recordId'));
    }

    @isTest
    static void testMissingObjectApiName() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Name}}', 'CaseRecord__c', 'Name__c', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(false, response.get('success'));
        System.assert(String.valueOf(response.get('errorMessage')).contains('objectApiName'));
    }

    @isTest
    static void testMissingFields() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>();

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(false, response.get('success'));
        System.assert(String.valueOf(response.get('errorMessage')).contains('fields'));
    }

    // Basic Field Extraction Tests
    @isTest
    static void testSuccessfulFieldExtraction() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id, Name__c, Description__c FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Name}}', 'CaseRecord__c', 'Name__c', null, false, null),
            createFieldDefinition('{{!Description}}', 'CaseRecord__c', 'Description__c', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.containsKey('{{!Name}}'));
        System.assertEquals(caseRecord.Name__c, mergeData.get('{{!Name}}'));
    }

    @isTest
    static void testFieldWithNullValue() {
        Test.startTest();
        CaseRecord__c caseRecord = new CaseRecord__c(
            Name__c = 'EXP-NULL-TEST',
            PersonAccount__c = [SELECT Id FROM Contact LIMIT 1].Id,
            Cliente__c = [SELECT Id FROM Account WHERE RecordType.DeveloperName = 'PersonAccount' LIMIT 1].Id,
            Description__c = null,
            RecordTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName()
                .get('CivilOrdinary')
                .getRecordTypeId()
        );
        insert caseRecord;

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!NullField}}', 'CaseRecord__c', 'Description__c', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.containsKey('{{!NullField}}'));
        System.assertEquals('', mergeData.get('{{!NullField}}'));
    }

    // Function Tests
    @isTest
    static void testTodayFunction() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFunctionDefinition('{{!TODAY}}', 'TODAY', 'dd/MM/yyyy'),
            createFunctionDefinition('{{!TODAY2}}', 'TODAY', 'yyyy-MM-dd')
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.size() >= 2);
    }

    @isTest
    static void testNowFunction() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFunctionDefinition('{{!NOW}}', 'NOW', 'dd/MM/yyyy HH:mm'),
            createFunctionDefinition('{{!NOW2}}', 'NOW', 'HH:mm:ss')
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.size() >= 2);
    }

    // Relationship Tests
    @isTest
    static void testRelationshipFieldExtraction() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id, PersonAccount__c FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!ContactFirstName}}', 'Contact', 'PersonAccount__r.FirstName', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.containsKey('{{!ContactFirstName}}'));
    }

    @isTest
    static void testAccountRelationshipExtraction() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id, Cliente__c FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!AccountLastName}}', 'Account', 'Cliente__r.LastName', null, false, null),
            createFieldDefinition('{{!AccountEmail}}', 'Account', 'Cliente__r.PersonEmail', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.size() >= 2);
    }

    // Field Path Normalization Tests
    @isTest
    static void testFieldPathNormalization() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!CLIENTE}}', 'ACCOUNT', 'CLIENTE__R.LASTNAME', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.containsKey('{{!CLIENTE}}'));
    }

    // Invalid Field Filtering Tests
    @isTest
    static void testInvalidObjectNameFiltering() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id, Name__c FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Name}}', 'CaseRecord__c', 'Name__c', null, false, null),
            createFieldDefinition('{{!IfBlock}}', '/IF', 'Field', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null);
        System.assert(!mergeData.containsKey('{{!IfBlock}}'));
    }

    @isTest
    static void testBlankObjectNameFiltering() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id, Name__c FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Valid}}', 'CaseRecord__c', 'Name__c', null, false, null),
            createFieldDefinition('{{!Blank}}', '', 'Name__c', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null);
    }

    // Multiple Field Tests
    @isTest
    static void testMultipleFieldsExtraction() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Name}}', 'CaseRecord__c', 'Name__c', null, false, null),
            createFieldDefinition('{{!Description}}', 'CaseRecord__c', 'Description__c', null, false, null),
            createFunctionDefinition('{{!TODAY}}', 'TODAY', 'dd/MM/yyyy'),
            createFieldDefinition('{{!ContactName}}', 'Contact', 'PersonAccount__r.FirstName', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.size() >= 4);
    }

    @isTest
    static void testResponseContentType() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id, Name__c FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Name}}', 'CaseRecord__c', 'Name__c', null, false, null)
        };

        RestRequest restRequest = new RestRequest();
        restRequest.requestBody = Blob.valueOf(JSON.serialize(request));
        RestContext.request = restRequest;
        RestContext.response = new RestResponse();

        GoogleDocsFieldValuesREST.getFieldValues();

        Test.stopTest();

        System.assertEquals('application/json', RestContext.response.headers.get('Content-Type'));
    }

    @isTest
    static void testPicklistFieldWithToLabel() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id, RecordType.DeveloperName FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!RecordType}}', 'CaseRecord__c', 'RecordType.DeveloperName', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.containsKey('{{!RecordType}}'));
    }

    @isTest
    static void testRelationshipPicklistField() {
        Test.startTest();
        Account personAccount = [SELECT Id FROM Account WHERE RecordType.DeveloperName = 'PersonAccount' LIMIT 1];
        personAccount.Province__pc = 'Barcelona';
        update personAccount;

        CaseRecord__c caseRecord = [SELECT Id, Cliente__c FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!AccountProvince}}', 'Account', 'Cliente__r.Province__pc', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.containsKey('{{!AccountProvince}}'));
    }

    @isTest
    static void testBlankFieldPathSkipped() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Valid}}', 'CaseRecord__c', 'Name__c', null, false, null),
            createFieldDefinition('{{!BlankPath}}', 'CaseRecord__c', '', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.containsKey('{{!Valid}}'));
    }

    @isTest
    static void testInvalidObjectName() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'InvalidObject__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Field}}', 'InvalidObject__c', 'Name__c', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null);
    }

    @isTest
    static void testSimplePicklistField() {
        Test.startTest();
        Account personAccount = [SELECT Id FROM Account WHERE RecordType.DeveloperName = 'PersonAccount' LIMIT 1];
        personAccount.BuyerPersona__pc = 'persona_2';
        update personAccount;

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = personAccount.Id;
        request.objectApiName = 'Account';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Persona}}', 'Account', 'BuyerPersona__pc', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.containsKey('{{!Persona}}'));
    }

    @isTest
    static void testStandardRelationshipField() {
        Test.startTest();
        CaseRecord__c caseRecord = [SELECT Id, CreatedById FROM CaseRecord__c LIMIT 1];

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = caseRecord.Id;
        request.objectApiName = 'CaseRecord__c';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!CreatedByName}}', 'User', 'CreatedBy.Name', null, false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null);
    }

    @isTest
    static void testDateTimeFieldFormatting() {
        Test.startTest();
        Account personAccount = [SELECT Id FROM Account WHERE RecordType.DeveloperName = 'PersonAccount' LIMIT 1];
        personAccount.PersonBirthdate = Date.newInstance(1990, 5, 15);
        update personAccount;

        GoogleDocsFieldValuesREST.FieldValuesRequest request = new GoogleDocsFieldValuesREST.FieldValuesRequest();
        request.recordId = personAccount.Id;
        request.objectApiName = 'Account';
        request.fields = new List<GoogleDocsFieldValuesREST.FieldDefinition>{
            createFieldDefinition('{{!Birthdate}}', 'Account', 'PersonBirthdate', 'dd/MM/yyyy', false, null),
            createFieldDefinition('{{!CreatedDate}}', 'Account', 'CreatedDate', 'dd/MM/yyyy HH:mm', false, null)
        };

        Map<String, Object> response = callRestEndpoint(request);
        Test.stopTest();

        System.assertEquals(true, response.get('success'));
        Map<String, Object> mergeData = (Map<String, Object>) response.get('mergeData');
        System.assert(mergeData != null && mergeData.containsKey('{{!Birthdate}}'));
        System.assert(mergeData.containsKey('{{!CreatedDate}}'));
    }

    // Helper methods
    private static GoogleDocsFieldValuesREST.FieldDefinition createFieldDefinition(
        String placeholder, String objectName, String fieldPath, String format, Boolean isFunction, String functionName) {
        GoogleDocsFieldValuesREST.FieldDefinition field = new GoogleDocsFieldValuesREST.FieldDefinition();
        field.placeholder = placeholder;
        field.objectName = objectName;
        field.fieldPath = fieldPath;
        field.format = format;
        field.isFunction = isFunction;
        field.functionName = functionName;
        return field;
    }

    private static GoogleDocsFieldValuesREST.FieldDefinition createFunctionDefinition(
        String placeholder, String functionName, String format) {
        GoogleDocsFieldValuesREST.FieldDefinition field = new GoogleDocsFieldValuesREST.FieldDefinition();
        field.placeholder = placeholder;
        field.isFunction = true;
        field.functionName = functionName;
        field.format = format;
        return field;
    }
}