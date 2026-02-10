@IsTest
public class ExpedientesTest {


    @IsTest
    static void testWonLostFlagsTriggerAction() {
        insert new Counter_del2__c(CI__c = 5);

		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Civil: Monitorio').getRecordTypeId();
		CaseRecord__c c = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.Id, Won__c = true, Lost__c = false);
		insert c;

        Test.startTest();
        new Expedientes.WonLostFlags().beforeInsert(new List<CaseRecord__c>{c});
        Test.stopTest();

        System.assertEquals(true, c.Won__c);
        System.assertEquals(false, c.Lost__c);
    }

    @IsTest
    static void testUpdateParentAccountLastCaseRecordIdTriggerAction() {
        
        insert new Counter_del2__c(CI__c = 5);

		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Civil: Monitorio').getRecordTypeId();
		CaseRecord__c c = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.Id, Won__c = true, Lost__c = false);
		insert c;

        Test.startTest();
        new Expedientes.UpdateParentAccountLastCaseRecordId().afterInsert(new List<CaseRecord__c>{c});
        Test.stopTest();

        Account updated = [SELECT LastCaseFileIdAux__pc FROM Account WHERE Id = : acc.Id];
        System.assertEquals(c.Id, updated.LastCaseFileIdAux__pc);
    }

    @IsTest
    static void testCopyIdToExternalIdTriggerAction() {

        insert new Counter_del2__c(CI__c = 5);

		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Civil: Monitorio').getRecordTypeId();
		CaseRecord__c c = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.Id, Won__c = true, Lost__c = false);
		insert c;

        Test.startTest();
        new Expedientes.CopyIdToExternalId().afterInsert(new List<CaseRecord__c>{c});
        Test.stopTest();

        CaseRecord__c updated = [SELECT ExternalID__c FROM CaseRecord__c WHERE Id = :c.Id];
        System.assertEquals(c.Id, updated.ExternalID__c);
    }
}