@isTest
public class ValValidationHelperTest {

    private static Account createAccount() {
        Account acc = new Account(
            FirstName = 'Max',
            LastName = 'Verstappen',
            DNI__pc = '33378183P'
        );
        insert acc;
        return acc;
    }

    private static Opportunity createOpportunity(Id accId) {
        Opportunity opp = new Opportunity(
            Name = 'Oportunidad Test',
            AccountId = accId,
            StageName = 'Prospecting',
            CloseDate = Date.today()
        );
        insert opp;
        return opp;
    }

    private static Valoracion__c createValoracion(Id oppId, String buyerPersona) {
        Valoracion__c val = new Valoracion__c(
            Opportunity__c = oppId,
            BuyerPersona__c = buyerPersona,
            Stage__c = 'Nueva'
        );
        insert val;
        return val;
    }

    // ✅ Nuevo método para crear la enfermedad requerida
    private static Disease__c createMasterDisease(String name) {
        Disease__c disease = new Disease__c(Name = name);
        insert disease;
        return disease;
    }

    private static DiseaseDetail__c createDisease(Id valId, String name) {
        Disease__c master = createMasterDisease(name);
        DiseaseDetail__c d = new DiseaseDetail__c(
            Name = name,
            Valoracion__c = valId,
            Disease__c = master.Id
        );
        insert d;
        return d;
    }

    private static void insertDocument(
        Id valId, Id accId, String type, String status, String category,
        Boolean isMedico, String reportType, Id diseaseId
    ) {
        DocumentTypification__c doc = new DocumentTypification__c(
            Type__c = type,
            Status__c = status,
            Account__c = accId,
            Valoracion__c = valId,
            Category__c = category
        );
        if (isMedico) {
            doc.ReportType__c = reportType;
            doc.DiseaseDetail__c = diseaseId;
        }
        insert doc;
    }

    @isTest
    static void testCheckCategoriaValidada_allCases() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id, 'persona_1');

        DiseaseDetail__c disease = createDisease(val.Id, 'Artrosis');

        insertDocument(val.Id, acc.Id, 'DNI', 'Validado', 'juridico', false, null, null);
        insertDocument(val.Id, acc.Id, 'Informe médico', 'Validado', 'medico', true, 'Asistencial', disease.Id);

        ValValidationHelper.ValidationRequest req = new ValValidationHelper.ValidationRequest();
        req.valoracionId = val.Id;

        Test.startTest();
        List<ValValidationHelper.ValidationResponse> result = ValValidationHelper.checkCategoriaValidada(new List<ValValidationHelper.ValidationRequest>{ req });
        Test.stopTest();

        System.assertEquals(1, result.size());
        System.assertEquals(true, result[0].juridicosValidados, 'Jurídicos deben estar validados');
        System.assertEquals(true, result[0].medicosValidados, 'Médicos deben estar validados');
    }

    @isTest
    static void testCheckCategoriaValidada_nothingValidated() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id);
        Valoracion__c val = createValoracion(opp.Id, 'persona_1');

        DiseaseDetail__c disease = createDisease(val.Id, 'Artrosis');

        insertDocument(val.Id, acc.Id, 'DNI', 'Pendiente de validar', 'juridico', false, null, null);
        insertDocument(val.Id, acc.Id, 'Informe médico', 'Pendiente de validar', 'medico', true, 'Asistencial', disease.Id);
        insertDocument(val.Id, acc.Id, 'Parte Baja', 'Validado', 'otros', false, null, null);
        insertDocument(val.Id, acc.Id, 'Parte Baja', 'Rechazado', 'otros', false, null, null);

        ValValidationHelper.ValidationRequest req = new ValValidationHelper.ValidationRequest();
        req.valoracionId = val.Id;

        Test.startTest();
        List<ValValidationHelper.ValidationResponse> result = ValValidationHelper.checkCategoriaValidada(new List<ValValidationHelper.ValidationRequest>{ req });
        Test.stopTest();

        System.assertEquals(1, result.size());
        System.assertEquals(false, result[0].juridicosValidados, 'Jurídicos no deben estar validados');
        System.assertEquals(false, result[0].medicosValidados, 'Médicos no deben estar validados');
    }
}