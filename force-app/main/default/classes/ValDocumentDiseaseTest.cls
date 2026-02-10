@IsTest
private class ValDocumentDiseaseTest {
    
    @TestSetup
    static void makeData(){
        
        Account acct = new Account(
            FirstName = 'Account',
            LastName = 'Test',
            PersonBirthdate = System.today() + 1,
            PersonEmail = 'testemail@gmail.com',
            Phone = '653134565',
            DNI__pc = '12345678F'
        );
        insert acct;

        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = acct.Id,
            CloseDate = System.today() + 1,
            StageName = 'Analysing'
        );
        insert opp;

        Valoracion__c val = new Valoracion__c(
            Name = 'Test Valoracion',
            Opportunity__c = opp.Id,
            BuyerPersona__c = 'persona_1',
            Stage__c = 'Bloque 1',
            Regimen_SS__c = DocumentTypificationTriggerHelper.RETA_ACCOUNT_REGIME_SS
        );
        insert val;

        Disease__c disease = new Disease__c(
            Name = 'Test Disease'
        );
        insert disease;

        DiseaseDetail__c diseaseDetail = new DiseaseDetail__c(
            Name = 'Test Disease',
            Valoracion__c = val.Id,
            Disease__c = disease.Id,
            Account__c = acct.Id,
            Opportunity__c = opp.Id
        );
        insert diseaseDetail;

        DiseaseDetail__c diseaseDetail2 = new DiseaseDetail__c(
            Name = 'Test Disease 2',
            Valoracion__c = val.Id,
            Disease__c = disease.Id,
            Account__c = acct.Id,
            Opportunity__c = opp.Id
        );
        insert diseaseDetail2;

        LaborSituationDetail__c laboralSituation = new LaborSituationDetail__c(
            Name = 'Test LaboralSituation',
            Valoracion__c = val.Id,
            Active__c = true,
            Type__c = DocumentTypificationTriggerHelper.SICK_LEAVE_LABORAL_SITUATION_TYPE
        );
        insert laboralSituation;

        DocumentTypification__c doc = new DocumentTypification__c(
            Name = 'Test DocumentTypification',
            Account__c = acct.Id,
            Status__c = 'Pendiente de validar',
            Valoracion__c = val.Id,
            Type__c = 'DNI',
            DiseaseDetail__c = diseaseDetail.iD
        );
        insert doc;

        INSSResolution__c inss = new INSSResolution__c(
            Name = 'INSS Resolution Test',
            Valoration__c = val.Id,
            LaborSituation__c = laboralSituation.Id
        );
        insert inss;
    }

    @isTest
    static void getDiseaseInformationTest(){

        DiseaseDetail__c disease = [SELECT Id FROM DiseaseDetail__c LIMIT 1];

        Test.startTest();
        DiseaseDetail__c result  = ValDocumentDiseaseController.getDiseaseInformation(disease.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The method doesn\'t return any record.');
    }

    @isTest
    static void updateDiseaseInformationTest_Text(){

        DiseaseDetail__c disease = [SELECT Id, Treatments__c FROM DiseaseDetail__c LIMIT 1];
        String treatmentString = 'Test';

        Test.startTest();
        ValDocumentDiseaseController.updateDiseaseInformation(disease.Id, 'Treatments__c', treatmentString, 'text', false, false, null);
        Test.stopTest();

        DiseaseDetail__c result = [SELECT Id, Treatments__c FROM DiseaseDetail__c LIMIT 1];

        Assert.areNotEqual(disease.Treatments__c, result.Treatments__c, 'The field is not updated.');
        Assert.areEqual(treatmentString, result.Treatments__c, 'The field value is not as expected.');
    }

    @isTest
    static void updateDiseaseInformationTest_Date(){

        DiseaseDetail__c disease = [SELECT Id, DiagnosisDate__c FROM DiseaseDetail__c LIMIT 1];
        String dateString = '2024-01-01';

        Test.startTest();
        ValDocumentDiseaseController.updateDiseaseInformation(disease.Id, 'DiagnosisDate__c', dateString, 'date', false, false, null);
        Test.stopTest();

        DiseaseDetail__c result = [SELECT Id, DiagnosisDate__c FROM DiseaseDetail__c LIMIT 1];

        Assert.areNotEqual(disease.DiagnosisDate__c, result.DiagnosisDate__c, 'The field is not updated.');
    }

    @isTest
    static void updateDiseaseInformationTest_Checkbox(){

        DiseaseDetail__c disease = [SELECT Id, No_Next_Visit__c FROM DiseaseDetail__c LIMIT 1];

        Test.startTest();
        ValDocumentDiseaseController.updateDiseaseInformation(disease.Id, null, null, 'checkbox', true, true, 'No_Next_Visit__c');
        Test.stopTest();

        DiseaseDetail__c result = [SELECT Id, No_Next_Visit__c FROM DiseaseDetail__c LIMIT 1];

        Assert.areNotEqual(disease.No_Next_Visit__c, result.No_Next_Visit__c, 'The field is not updated.');
        Assert.isTrue(result.No_Next_Visit__c, 'The field value is not as expected.');
    }

    @isTest
    static void getDocumentAttachmentsTest() {
        DiseaseDetail__c disease = [SELECT Id FROM DiseaseDetail__c LIMIT 1];

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

        Test.startTest();
        ValDocumentDiseaseHelper.VisibleAttachments result  = ValDocumentDiseaseController.getDocumentAttachments(disease.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The method doesn\'t return any record.');
    }

    @isTest
    static void getDocumentAttachmentsTest_MedicalReport() {
        DiseaseDetail__c disease = [SELECT Id FROM DiseaseDetail__c LIMIT 1];

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = ValDocumentDiseaseHelper.MEDICAL_REPORT_DOCUMENT_TYPIFICATION;
        update doc;

        Test.startTest();
        ValDocumentDiseaseHelper.VisibleAttachments result  = ValDocumentDiseaseController.getDocumentAttachments(disease.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The method doesn\'t return any record.');
    }

    @isTest
    static void getDocumentAttachmentsTest_MedicalReport_Validated() {
        DiseaseDetail__c disease = [SELECT Id FROM DiseaseDetail__c LIMIT 1];

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = ValDocumentDiseaseHelper.MEDICAL_REPORT_DOCUMENT_TYPIFICATION;
        doc.Status__c = 'Validado';
        update doc;

        Test.startTest();
        ValDocumentDiseaseHelper.VisibleAttachments result  = ValDocumentDiseaseController.getDocumentAttachments(disease.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The method doesn\'t return any record.');
    }

    @isTest
    static void getDocumentAttachmentsTest_MedicalReport_Rejected() {
        DiseaseDetail__c disease = [SELECT Id FROM DiseaseDetail__c LIMIT 1];

        DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];
        doc.Type__c = ValDocumentDiseaseHelper.MEDICAL_REPORT_DOCUMENT_TYPIFICATION;
        doc.Status__c = 'Rechazado';
        update doc;

        Test.startTest();
        ValDocumentDiseaseHelper.VisibleAttachments result  = ValDocumentDiseaseController.getDocumentAttachments(disease.Id);
        Test.stopTest();

        Assert.isNotNull(result, 'The method doesn\'t return any record.');
    }

    @isTest
    static void sendDiseaseAttachmentTest() {

        List<DiseaseDetail__c> lstDiseases = [SELECT Id, Valoracion__c, Disease__r.Name FROM DiseaseDetail__c LIMIT 1];

        Test.startTest();
        ValDocumentDiseaseController.sendDiseaseAttachment('[{"fileName":"DocumentTypification_test1.pdf", "fileContent": "ccvdfvd"}]', lstDiseases[0].Id, lstDiseases[0].Disease__r.Name, 'Informe médico');
        Test.stopTest();
    }
}