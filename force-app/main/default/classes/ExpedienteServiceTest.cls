@IsTest
public class ExpedienteServiceTest {

    @IsTest
    static void testSetWonLostFlags() {
        CaseRecord__c c1 = new CaseRecord__c(
            Name__c = 'Caso Ganado',
            SentenceNotificationDate__c = Date.today(),
            SentenceType__c = 'Sentencia estimatoria'
        );
        CaseRecord__c c2 = new CaseRecord__c(
            Name__c = 'Caso Perdido',
            SentenceNotificationDate__c = Date.today(),
            SentenceType__c = 'Sentencia desestimatoria'
        );

        List<CaseRecord__c> casos = new List<CaseRecord__c>{c1, c2};

        Test.startTest();
        ExpedienteService.setWonLostFlags(casos);
        Test.stopTest();

        System.assertEquals(true, c1.Won__c);
        System.assertEquals(false, c1.Lost__c);
        System.assertEquals(false, c2.Won__c);
        System.assertEquals(true, c2.Lost__c);
    }

    @IsTest
    static void testCopyIdToExternalId() {
        insert new Counter_del2__c(CI__c = 5);

		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Civil: Monitorio').getRecordTypeId();
		CaseRecord__c c = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.Id, Won__c = true, Lost__c = false);
		insert c;

        c.ExternalID__c = c.id;
        update c;

        Test.startTest();
        ExpedienteService.copyIdToExternalId(new List<CaseRecord__c>{c});
        Test.stopTest();

        // Como no insertamos, comprobamos que el objeto en memoria se actualiza
        System.assertEquals(c.Id, c.ExternalID__c);
    }

    @IsTest
    static void testSetAccountLastCaseRecordId() {
        insert new Counter_del2__c(CI__c = 5);

		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Civil: Monitorio').getRecordTypeId();
		CaseRecord__c c = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.Id, Won__c = true, Lost__c = false);
		insert c;

        acc.LastCaseFileIdAux__pc = c.Id;
        update acc;

        Test.startTest();
        ExpedienteService.setAccountLastCaseRecordId(new List<CaseRecord__c>{c});
        Test.stopTest();

        System.assertEquals(c.Id, acc.LastCaseFileIdAux__pc);
    }

    @IsTest
    static void testGetOpenCaseRecordsWithBlankAccount() {
        Test.startTest();
        List<CaseRecord__c> result = ExpedienteService.getOpenCaseRecords(null);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }
}