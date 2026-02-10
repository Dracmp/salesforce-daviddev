@isTest
private class QuipChangesGeneratorTest {

	@isTest
	static void itShould() {
		String test = '<p id='+'KdOACAm5ycN'+' class='+'line'+'><b>[[Exp__Cliente_Tratamiento]] [[Exp__Cliente_Nombre__c]], </b>mayor de edad, nacido en fecha [[Exp__Cliente_FechaNacimiento]], con D.N.I. nº [[Exp__Cliente_Nif]], de profesión [[Exp__Autodef_Profesión]], vecino de [[Exp__Cliente_Poblacion]] ([[Exp__Cliente_CodigoPostal]] - [[Exp__Cliente_Provincia]]), [[Exp__Cliente_Direccion]], designando como domicilio a efectos de todo tipo de notificaciones y citaciones a <b>[[Exp__Letrado_Tratamiento]] [[Exp__Letrado_Nombre]]</b>, Col. [[Exp__Letrado_NumeroColegiado]] ICAB, en calle Muntaner, nº 177, pral. A, 08036-BARCELONA, nº de fax 93 179 70 40, ante el Juzgado de lo Social de Barcelona comparezco y, como mejor en derecho proceda, <b>DIGO:</b></p>';
		System.assertEquals(12, QuipChangesGenerator.getTemplateFields(test).size());
	}

	@isTest
	static void itShould2() {
		String test = '<p id='+'KdOACAm5ycN'+' class='+'line'+'><b> [[name]];</b></p>';
		Set<String> testset = new Set<String>{'Exp__Cliente_Nombre'};
		Map<String, String> myMap = new Map<String, String>();
		myMap.put('Exp__Cliente_Nombre', 'Exp__Cliente_Nombre__c');

		insert new Counter_del2__c(CI__c = 5);
		String recTypeIdAcc = [select Id from RecordType where (Name='Persona física') and (SobjectType='Account')].Id;
		Account acc = new Account(RecordTypeID = recTypeIdAcc, FirstName = 'Anton', LastName ='Solomin');
   		insert acc;

        Id recTypeId = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByName().get('Civil: Monitorio').getRecordTypeId();
		CaseRecord__c rec = new CaseRecord__c(RecordTypeId = recTypeId, Cliente__c = acc.id);
		insert rec;
		
		System.assertEquals(new map<String,String>(), QuipChangesGenerator.getChangeSetRecord(test, testset, rec));
	}

}