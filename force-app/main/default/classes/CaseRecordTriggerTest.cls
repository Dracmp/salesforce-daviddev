@isTest
private class CaseRecordTriggerTest {

	private static final String CURRENT_YEAR = String.valueOf(System.today().year());

	@isTest
	static void nameChangeTest() {

		insert new Counter_del2__c(CI__c = 5);

		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Civil: Monitorio').getRecordTypeId();
		CaseRecord__c rec = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.id);
		insert rec;

		CaseRecord__c result = [SELECT Id, CustomName__c FROM CaseRecord__c WHERE Cliente__c = : acc.id ];
        System.assertEquals('CI ' + CURRENT_YEAR + '/5', result.CustomName__c);
        delete rec;
	}

	@isTest
	static void nameChangeTest2() {

		insert new Counter_del2__c(LA__c = 5);

		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Laboral: Impugnación sanción').getRecordTypeId();
		CaseRecord__c rec = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.id);
		insert rec;
		rec.INSSResolution__c = true;
		CaseRecord__c result = [SELECT Id, CustomName__c FROM CaseRecord__c WHERE Cliente__c = : acc.id ];
        System.assertEquals('LA ' + CURRENT_YEAR + '/5', result.CustomName__c);
	}

	@isTest
	static void nameChangeTest3() {

		insert new Counter_del2__c(SS__c = 5);

		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
        insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Seguridad Social: Alta médica').getRecordTypeId();
		CaseRecord__c rec = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.id, DateOfEffects__c = System.today());
		insert rec;

		CaseRecord__c result = [SELECT Id, CustomName__c FROM CaseRecord__c WHERE Cliente__c = : acc.id ];
        System.assertEquals('SS ' + CURRENT_YEAR + '/5', result.CustomName__c);
	}
}