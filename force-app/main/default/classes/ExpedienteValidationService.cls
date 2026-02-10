public with sharing class ExpedienteValidationService {

	public ExpedienteValidationService() {
	}

	private static Expediente_Validation__c getRecord(String fieldName) {
		return ExpedienteValidationRepository.getRecordByName(fieldName);
	}

	public static Set<String> getRequredFields(String fieldName) {
		Expediente_Validation__c record = getRecord(fieldName);
		if (record != null) {
			if ( String.isBlank( record.Required__c )) {
				return new Set<String>();
			} else {
				return new Set<String>( record.Required__c.split(';') );
			}
		} else {
			return new Set<String>();
		}
	}


}