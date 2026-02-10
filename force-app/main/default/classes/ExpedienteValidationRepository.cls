public with sharing class ExpedienteValidationRepository {

	public static List<Expediente_Validation__c> getAllRecords() {
		List<Expediente_Validation__c> validations = new List<Expediente_Validation__c>();
		try {
			List<Expediente_Validation__c> query = [
				SELECT Id, Name, Required__c 
				FROM Expediente_Validation__c
				LIMIT: Limits.getLimitQueryRows()
			];
			validations.addAll(query);
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
		return validations;
	}

	public static Expediente_Validation__c getRecordByName(String fieldName) {
		List<Expediente_Validation__c> validations = new List<Expediente_Validation__c>();
		try {
			List<Expediente_Validation__c> query = [
				SELECT Id, Name, Required__c 
				FROM Expediente_Validation__c
				WHERE Name =: fieldName
			];
			validations.addAll(query);
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
		if (validations.size() > 0) {
			return validations[0];
		} else {
			return null;
		}
	}


}