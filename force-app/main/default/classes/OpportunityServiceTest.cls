@IsTest
public class OpportunityServiceTest {

    private static String pick(String fieldApi) {
        Schema.SObjectField f = Opportunity.SObjectType.getDescribe()
                                  .fields.getMap().get(fieldApi);
        if (f == null) return null;
        List<Schema.PicklistEntry> vals = f.getDescribe().getPicklistValues();
        return vals.isEmpty() ? null : vals[0].getValue();
    }

    @TestSetup
    static void setup() {
        Account acc = new Account(
            FirstName='Ana', LastName='García',
            PersonEmail='ana@example.com',
            PersonBirthdate=Date.today().addYears(-40),
            Province__pc='B', Profession__pc='Dependienta'
        );
        insert acc;

        Id stdPbId = Test.getStandardPricebookId();
        update new Pricebook2(Id=stdPbId, IsActive=true);

        List<String> prodNames = new List<String>{
            'Despido','Incapacidad permanente',
            'Complemento de paternidad','Complemento de paternidad 25'
        };
        List<Product2> prods = new List<Product2>();
        for (String n : prodNames) prods.add(new Product2(Name=n,IsActive=true));
        insert prods;

        List<PricebookEntry> stdPrices = new List<PricebookEntry>();
        for (Product2 p : prods) stdPrices.add(
            new PricebookEntry(Pricebook2Id=stdPbId, Product2Id=p.Id,
                               UnitPrice=100, IsActive=true));
        insert stdPrices;

        insert new List<Opportunity>{
            opp(acc.Id,stdPbId,'01','05'),
            opp(acc.Id,stdPbId,'01','03'),
            opp(acc.Id,stdPbId,'01','04'),
            opp(acc.Id,stdPbId,'01','08'),
            opp(acc.Id,stdPbId,'01','09'),
            opp(acc.Id,stdPbId,'01','11'),
            opp(acc.Id,stdPbId,'02','16'),
            opp(acc.Id,stdPbId,'02','05'),
            opp(acc.Id,stdPbId,'02','01'),
            opp(acc.Id,stdPbId,'04','07'),
            opp(acc.Id,stdPbId,'04','16'),
            opp(acc.Id,stdPbId,'02','99')
        };
    }

    /* Helper para Opportunity */
    private static Opportunity opp(Id accId, Id pbId, String src, String persona) {
        return new Opportunity(
            AccountId=accId,
            Name='Test '+src+'-'+persona,
            StageName='Prospecting',
            CloseDate=Date.today().addDays(30),
            Pricebook2Id=pbId,
            Source__c=src,
            BuyerPersona__c=persona,
            FechaBajaMedica__c=Date.today().addMonths(-3),
            MainDisease__c='Lesión',
            YearsWorked__c=15,
            WorkedYearsLast10__c=8,
            Regulatory_base__c=2000,
            ResultadoGi__c=24000,
            ResultadoIpa__c=18000,
            ResultadoIpt__c=12000,
            InPersonBooking__c=false,
            Type = 'IP'
        );
    }


    @IsTest static void testDisplayAndCheckbox() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        System.assert(!String.isBlank(
            OpportunityService.getDisplayName('StageName','doc',null)));

        OpportunityService.updateRecord(opp.Id,'InPersonBooking__c');
        System.assert([SELECT InPersonBooking__c FROM Opportunity WHERE Id=:opp.Id]
                      .InPersonBooking__c);
    }

    @IsTest static void testPricebookLineItemsAndName() {
        Opportunity template = [SELECT AccountId, Source__c, BuyerPersona__c, Type FROM Opportunity LIMIT 1];
        Opportunity tmp = new Opportunity(
            AccountId       = template.AccountId,
            StageName       = 'Prospecting',
            CloseDate       = Date.today().addDays(15),
            Source__c       = template.Source__c,
            BuyerPersona__c = template.BuyerPersona__c
        );
        insert tmp;

        OpportunityService.setPricebook(new List<Opportunity>{tmp});
        System.assertNotEquals(null,tmp.Pricebook2Id);

        List<Opportunity> opps =
            [SELECT Id, Pricebook2Id, Source__c, BuyerPersona__c, AccountId, Name, Type FROM Opportunity];
        Test.startTest();
        List<OpportunityLineItem> lis = OpportunityService.generateLineItems(opps);
        Test.stopTest();
        System.assert(lis.size()>0);

        OpportunityService.setName(opps);
        String today = System.now().format('dd/MM/yyyy');
        for (Opportunity o : opps) System.assert(o.Name.contains(today));
    }

    @IsTest static void testCallScriptAndCloseDate() {
        List<Opportunity> opps =
            [SELECT Id, StageName, BuyerPersona__c, CallScript__c, AccountId, WorkingSituation__c, FechaBajaMedica__c, SStype__c,
             YearsWorked__c, WorkedYearsLast10__c, DissabiltyCause__c, Regulatory_base__c, ResultadoGi__c, ResultadoIpa__c,
             ResultadoIpt__c, GananciaTeoricaGranInvalidez__c, GananciaTeoricaPermanenteAbsoluta__c, GananciaTeoricaPermanenteTotal__c,
             MainDisease__c, NotificationDate__c, ActualIPGrade__c, ImportePensionAnterior__c, TieneIpReconocida__c,
             OriginalIP__c, ImportePensionReconocido__c, FinePlazo__c FROM Opportunity];
        Map<Id,Opportunity> prev = new Map<Id,Opportunity>();
        for (Opportunity o:opps) prev.put(o.Id,o.clone(false));

        OpportunityService.setCallScript(opps);

        for (Opportunity o:opps) o.StageName='Closed Won';
        OpportunityService.setAsClosedWon(opps);
        OpportunityService.setCloseDate(opps,prev);
        update opps;

        System.assertEquals(Date.today(),
            [SELECT CloseDate FROM Opportunity LIMIT 1].CloseDate);
    }

    @IsTest static void testUtilities() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        System.assert(OpportunityService.isOpportunity(opp.Id));

        OpportunityService.updateOpportunityCheckbox(opp.Id,'InPersonBooking__c',opp.Id);

        Test.startTest();
        OpportunityService.sendContractEmail(new Set<Id>{opp.Id});
        Test.stopTest();

        List<Opportunity> allOpps =
            [SELECT Id, AccountId, StageName FROM Opportunity];

        OpportunityService.roundRobin(allOpps);
        OpportunityService.roundRobinG1(allOpps);
        OpportunityService.preventDeleteOnCadence(allOpps);

        Opportunity lost = allOpps[0];
        Opportunity lostPrev = lost.clone(false);
        lost.StageName='Closed Lost';
        OpportunityService.unenrollOpportunities(
            new List<Opportunity>{lost},
            new Map<Id,Opportunity>{ lost.Id => lostPrev });
    }
}