@isTest
private class FormCP2025ControllerTest {

    // 1) calculateArrearsFromLWC: resolución nula → excepción AuraHandledException
    @isTest
    static void testCalculateArrearsFromLWC_nullDate() {
        Boolean thrown = false;
        try {
            FormComplementoPaternidad2025Controller.calculateArrearsFromLWC(
                null, 2, 100
            );
        } catch (AuraHandledException e) {
            thrown = true;
        }
        System.assert(thrown, 'Se esperaba AuraHandledException para fecha nula');
    }

    // 2) calculateArrearsFromLWC: hijos inválidos (null y 0) → excepción AuraHandledException
    @isTest
    static void testCalculateArrearsFromLWC_invalidChildren() {
        Date validDate = Date.newInstance(2020, 6, 1);

        Boolean thrown1 = false;
        try {
            FormComplementoPaternidad2025Controller.calculateArrearsFromLWC(
                validDate, null, 100
            );
        } catch (AuraHandledException e) {
            thrown1 = true;
        }
        System.assert(thrown1, 'Se esperaba AuraHandledException para children=null');

        Boolean thrown2 = false;
        try {
            FormComplementoPaternidad2025Controller.calculateArrearsFromLWC(
                validDate, 0, 100
            );
        } catch (AuraHandledException e) {
            thrown2 = true;
        }
        System.assert(thrown2, 'Se esperaba AuraHandledException para children<1');
    }

    // 3) createLead sin FirstName o Email → excepción AuraHandledException
    @isTest
    static void testCreateLead_missingFields() {
        Lead l = new Lead(
            LastName = 'Doe',
            Company  = 'TestCo'
        );
        Boolean thrown = false;
        try {
            FormComplementoPaternidad2025Controller.createLead(l);
        } catch (AuraHandledException e) {
            thrown = true;
        }
        System.assert(thrown, 'Se esperaba AuraHandledException por campos faltantes');
    }

    // ------- Métodos felices para cálculo de atrasos -------

    @isTest
    static void testCalculateArrearsFromLWC_positivePaths() {
        // Inverse revaloración (2018)
        Decimal inv = FormComplementoPaternidad2025Controller.calculateArrearsFromLWC(
            Date.newInstance(2018, 3, 10), 3, 100
        );
        System.assert(inv > 0, 'InverseReval debe dar >0');

        // By-year (2022)
        Decimal byYear = FormComplementoPaternidad2025Controller.calculateArrearsFromLWC(
            Date.newInstance(2022, 5, 1), 1, null
        );
        System.assert(byYear > 0, 'ByYear debe dar >0');

        // Fuera de rango (<2016)
        Decimal zero = FormComplementoPaternidad2025Controller.calculateArrearsFromLWC(
            Date.newInstance(2015, 12, 31), 2, 100
        );
        System.assertEquals(0, zero, 'Fuera de rango debe devolver 0');
    }

    // 4) InvocableMethod para Flow
    @isTest
    static void testCalculateArrearsFromFlow() {
        FormComplementoPaternidad2025Controller.InputArrears inp =
            new FormComplementoPaternidad2025Controller.InputArrears();
        inp.resolutionDate = Date.newInstance(2022, 1, 1);
        inp.children       = 2;
        inp.basePension    = 100;
        List<FormComplementoPaternidad2025Controller.OutputArrears> outList =
            FormComplementoPaternidad2025Controller.calculateArrearsFromFlow(
                new List<FormComplementoPaternidad2025Controller.InputArrears>{ inp }
            );
        System.assertEquals(1, outList.size(), 'Debe devolver un resultado');
        System.assert(outList[0].arrears > 0, 'El arrears debe ser > 0');
    }

    // 5) createLead flujo feliz sin fecha de resolución
    @isTest
    static void testCreateLead_successNoResolution() {
        Lead l = new Lead(
            FirstName = 'Ana',
            LastName  = 'Lopez',
            Email     = 'ana.lopez@example.com',
            Company   = 'TestCo'
        );
        Id newId = FormComplementoPaternidad2025Controller.createLead(l);
        Lead created = [SELECT Status, LeadSource, Rating, buyerPersona__c, Arrears__c
                        FROM Lead WHERE Id = :newId];
        System.assertEquals('Nuevo', created.Status);
        System.assertEquals('Form', created.LeadSource);
        System.assertEquals('Hot', created.Rating);
        System.assertEquals('persona_16', created.buyerPersona__c);
        System.assertEquals(null, created.Arrears__c);
    }

    // 6) createLead éxito rama inverseReval
    @isTest
    static void testCreateLead_successInverseReval() {
        Lead l = new Lead(
            FirstName                  = 'Luis',
            LastName                   = 'Martinez',
            Email                      = 'luis.m@example.com',
            Company                    = 'TestCo',
            Children__c                = 3,
            PensionAmount__c           = 150,
            ResolutionDatePaternity__c = Date.newInstance(2018,4,1)
        );
        Id id2 = FormComplementoPaternidad2025Controller.createLead(l);
        Lead got = [SELECT Arrears__c FROM Lead WHERE Id = :id2];
        System.assert(got.Arrears__c > 0, 'Arrears debe ser > 0');
    }

    // 7) createLead éxito rama byYear
    @isTest
    static void testCreateLead_successByYear() {
        Lead l = new Lead(
            FirstName                  = 'Marta',
            LastName                   = 'Gomez',
            Email                      = 'marta.g@example.com',
            Company                    = 'TestCo',
            Children__c                = 2,
            ResolutionDatePaternity__c = Date.newInstance(2022,7,1)
        );
        Id id3 = FormComplementoPaternidad2025Controller.createLead(l);
        Lead got = [SELECT Arrears__c FROM Lead WHERE Id = :id3];
        System.assert(got.Arrears__c > 0, 'Arrears debe ser > 0');
    }
}