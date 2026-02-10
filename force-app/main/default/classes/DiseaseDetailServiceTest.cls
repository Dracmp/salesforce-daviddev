@isTest
private class DiseaseDetailServiceTest {
    private static DiseaseDetailService.IDiseaseDetailService service = new DiseaseDetailService.DiseaseDetailServiceImpl();
    
    static Id interviewId;
    static Id mainDiseaseId;
    static Disease__c disease;
    static List<Disease__c> diseases;
    static DiseaseDetail__c dS;
    
    @TestSetup
    static void setupTestData() {
        
        diseases = new List<Disease__c>();
        
        for (Integer i = 0; i < 5; i++) {
            Disease__c disease = new Disease__c(Name = 'Disease ' + i);
            diseases.add(disease);
        }
        
        insert diseases;
        
        Disease__c diseaseNotFound = new Disease__c(Name = 'Infecciosas');
        insert diseaseNotFound;
        Disease__c diseaseNotFound2 = new Disease__c(Name = 'Peligrosas');
        insert diseaseNotFound2;
        
        mainDiseaseId = diseases[0].Id;
        
        CalculatorInterview__c cI = new CalculatorInterview__c();
        insert cI;
        
        interviewId = [SELECT Id FROM CalculatorInterview__c LIMIT 1].Id;
        
        dS = new DiseaseDetail__c (Name = 'Test', Respuestas_Calculadora__c = interviewId, Disease__c = mainDiseaseId );
        insert ds;
        
        Account acc = new Account(Name = 'Test');
        insert acc;
        
        Opportunity opp = new Opportunity(Name = 'Test', StageName= 'Closed Lost', CloseDate = Date.newInstance(2016, 12, 9));
        insert opp;
        
        Valoracion__c valoracion = new Valoracion__c(Name = 'Test');
        insert valoracion;

         List<Lead> leads = new List<Lead>{
            new Lead(
                FirstName='LeadService', LastName='Test1',
                Email='leadservice@test.com', Status= 'New'            
            )
        };
        insert leads;
    }
    
    
    @IsTest
    static void testGetDiseasesForCIP() {        
        Test.startTest();
        Map<String, Object> result = service.getDiseasesForCIP('testParam');
        Test.stopTest();
        
        System.assert(result.containsKey('diseases'), 'El resultado debe contener la clave diseases');
        System.assert(result.containsKey('found'), 'El resultado debe contener la clave found');
    }
    
    @IsTest
    static void testCreateMainDisease() {
        setupTestData();
        
        Test.startTest();
        Map<String, Object> result = service.createMainDisease(mainDiseaseId, interviewId, 'Accidente de Trabajo');
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'Debe ser exitoso al crear la enfermedad principal.');
    }
    
    @IsTest
    static void testCreateMainDiseaseNotFound() {
        setupTestData();
        
        Map<String, Object> diseaseNotFoundMap = new Map<String, Object>{
            'input' => 'Intención de prueba',
            'speciality' => 'Infecciosas'
        };
        
        Test.startTest();
        Map<String, Object> result = service.createMainDiseaseNotFound(diseaseNotFoundMap, interviewId, 'Accidente de Trabajo');
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'Debe ser exitoso al crear la enfermedad principal no encontrada.');
    }
    
    @IsTest
    static void testCreateSecondaryDiseases() {
        setupTestData();
        
        List<Map<Object, Object>> secondaryDiseasesMap = new List<Map<Object, Object>>();
        Map<Object, Object> secondaryDisease = new Map<Object, Object>{ 'value' => mainDiseaseId };
        secondaryDiseasesMap.add(secondaryDisease);
        
        List<Map<String, Object>> inputDiseaseNotFoundMap = new List<Map<String, Object>>();
        Map<String, Object> diseaseNotFound = new Map<String, Object>{
            'speciality' => 'Infecciosas',
            'input' => 'Prueba'
        };
        inputDiseaseNotFoundMap.add(diseaseNotFound);
        
        Test.startTest();
        Map<String, Object> result = service.createSecondaryDiseases(secondaryDiseasesMap, inputDiseaseNotFoundMap, interviewId, 'Accidente de Trabajo');
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'Debe ser exitoso al crear enfermedades secundarias.');
    }
    
    @IsTest
    static void testAssociateDiseaseDetailToAccount() {
        
        setupTestData();
        
        Id accountId = [SELECT Id FROM Account WHERE Name = 'Test' LIMIT 1].Id;
        
        Test.startTest();
        service.associateDiseaseDetailToAccount(accountId, new List<DiseaseDetail__c>{dS});
        Test.stopTest();
        
        List<DiseaseDetail__c> updatedDiseaseDetails = [SELECT Id, Account__c FROM DiseaseDetail__c WHERE Id IN :new List<Id>{dS.Id}];
        for (DiseaseDetail__c dd : updatedDiseaseDetails) {
            System.assertEquals(accountId, dd.Account__c, 'El DiseaseDetail debe estar asociado al Account');
        }
    }
    
    @IsTest
    static void testAssociateDiseaseDetailToOpportunity() {
        setupTestData();
        
        Id oppId = [SELECT Id FROM Opportunity WHERE Name = 'Test' LIMIT 1].Id;
        
        Test.startTest();
        service.associateDiseaseDetailToOpportunity(oppId, new List<DiseaseDetail__c>{dS});
        Test.stopTest();
        
        List<DiseaseDetail__c> updatedDiseaseDetails = [SELECT Id, Opportunity__c FROM DiseaseDetail__c WHERE Id IN :new List<Id>{dS.Id}];
        for (DiseaseDetail__c dd : updatedDiseaseDetails) {
            System.assertEquals(oppId, dd.Opportunity__c, 'El DiseaseDetail debe estar asociado a la Opportunity');
        }
    }

     @IsTest
    static void testAssociateDiseaseDetailToValoration() {
        setupTestData();
        
        Id valId = [SELECT Id FROM Valoracion__c WHERE Name = 'Test' LIMIT 1].Id;
        
        Test.startTest();
            service.associateDiseaseDetailToValoration(valId, new List<DiseaseDetail__c>{dS});
        Test.stopTest();
        
        List<DiseaseDetail__c> updatedDiseaseDetails = [SELECT Id, Valoracion__c FROM DiseaseDetail__c WHERE Id IN :new List<Id>{dS.Id}];
        for (DiseaseDetail__c dd : updatedDiseaseDetails) {
            System.assertEquals(valId, dd.Valoracion__c, 'El DiseaseDetail debe estar asociado a la Valoración');
        }
    }
    
    @IsTest
    static void testCreateDisease() {
        setupTestData();
        
        NewClientOpportunityController.DiseaseDetailDTO diseaseDetailDTO = new NewClientOpportunityController.DiseaseDetailDTO();
        diseaseDetailDTO.mainDiseaseId = mainDiseaseId;
        diseaseDetailDTO.accountId = [SELECT Id FROM Account WHERE Name = 'Test' LIMIT 1].Id;
        diseaseDetailDTO.oppId = [SELECT Id FROM Opportunity WHERE Name = 'Test' LIMIT 1].Id;
        diseaseDetailDTO.valorationId = [SELECT Id FROM Valoracion__c LIMIT 1].Id;
        
        List<Map<Object, Object>> secondaryDiseasesMap = new List<Map<Object, Object>>{
            new Map<Object, Object>{ 'value' => mainDiseaseId }
        };
        diseaseDetailDTO.secondaryDiseasesMap = secondaryDiseasesMap;
        
        List<Map<String, Object>> inputDiseaseNotFoundMap = new List<Map<String, Object>>{
            new Map<String, Object>{
                'speciality' => 'Infecciosas',
                'input' => 'Test Input',
                'type' => 'primary'
            }
        };
        diseaseDetailDTO.inputDiseaseNotFoundMap = inputDiseaseNotFoundMap;
        
        Test.startTest();
        Map<String, Object> result = NewClientOpportunityController.createDisease(diseaseDetailDTO);
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'), 'El método debe ejecutarse con éxito.');
        System.assert(result.containsKey('diseaseDetailId'), 'El resultado debe incluir diseaseDetailId.');
        
        List<DiseaseDetail__c> createdDiseaseDetails = [
            SELECT Id, Disease__c, Main_Disease__c, Account__c, Opportunity__c, Valoracion__c
            FROM DiseaseDetail__c
            WHERE Account__c = :diseaseDetailDTO.accountId AND Opportunity__c = :diseaseDetailDTO.oppId
        ];
        System.assert(!createdDiseaseDetails.isEmpty(), 'Deben haberse creado registros de DiseaseDetail.');
        for (DiseaseDetail__c dd : createdDiseaseDetails) {
            System.assertEquals(diseaseDetailDTO.accountId, dd.Account__c, 'El DiseaseDetail debe estar asociado a la Account.');
            System.assertEquals(diseaseDetailDTO.oppId, dd.Opportunity__c, 'El DiseaseDetail debe estar asociado a la Opportunity.');
        }
    }
    
    
    @IsTest
    static void testCreateSecondaryDiseasesFromForm() {
        setupTestData();
        
        DiseaseDetail__c diseaseDetail = new DiseaseDetail__c(
            Account__c = [SELECT Id FROM Account WHERE Name = 'Test' LIMIT 1].Id,
        Opportunity__c = [SELECT Id FROM Opportunity WHERE Name = 'Test' LIMIT 1].Id,
        Valoracion__c = [SELECT Id FROM Valoracion__c LIMIT 1].Id
            );
        
        List<Map<Object, Object>> secondaryDiseasesMap = new List<Map<Object, Object>>{
            new Map<Object, Object>{ 'value' => mainDiseaseId }
        };
        
        Test.startTest();
        Map<String, Object> result = service.createDiseasesFromOppForm(
            diseaseDetail,
        mainDiseaseId,
        new Map<String, Object>(),
        secondaryDiseasesMap,
        null
            );
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'),
        'El método debe ser exitoso al crear enfermedades secundarias.');
        
        List<DiseaseDetail__c> secondaryDiseaseDetails = [
            SELECT Id, Disease__c, Main_Disease__c FROM DiseaseDetail__c
            WHERE Account__c = :diseaseDetail.Account__c AND Main_Disease__c = false
        ];
        System.assert(!secondaryDiseaseDetails.isEmpty(), 'Deben haberse creado registros de enfermedades secundarias.');
    }
    
    @IsTest
    static void testCreateDiseasesWithValidInputDiseaseNotFoundMap() {
        setupTestData();
        
        DiseaseDetail__c diseaseDetail = new DiseaseDetail__c(
            Account__c = [SELECT Id FROM Account WHERE Name = 'Test' LIMIT 1].Id,
        Opportunity__c = [SELECT Id FROM Opportunity WHERE Name = 'Test' LIMIT 1].Id,
        Valoracion__c = [SELECT Id FROM Valoracion__c LIMIT 1].Id
            );
        
        List<Map<String, Object>> inputDiseaseNotFoundMap = new List<Map<String, Object>>{
            new Map<String, Object>{
                'speciality' => 'Infecciosas',
                'input' => 'Test Input',
                'type' => 'primary'
            }
        };
        
        Test.startTest();
        Map<String, Object> result = service.createDiseasesFromOppForm(
            diseaseDetail,
        mainDiseaseId,
        inputDiseaseNotFoundMap.get(0),
        null,
        inputDiseaseNotFoundMap
            );
        Test.stopTest();
        
        System.assertEquals(true, result.get('success'),
        'El método debe ser exitoso con un inputDiseaseNotFoundMap válido.');
    }

    @IsTest
    static void testCreateDiseaseFromWeb() {  
        List<DiseaseDetail__c> diseases = new List<DiseaseDetail__c>{
            new DiseaseDetail__c(
                Name = 'Test' ,
                Disease__c = [SELECT Id FROM Disease__c WHERE Name = 'Infecciosas' LIMIT 1].Id
            )
        };

        Test.startTest();
            service.createDiseaseFromWeb(diseases);
        Test.stopTest();
    }   
}