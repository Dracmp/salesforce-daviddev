public with sharing class SelectedDocumentValidation {

	private SObject record; 
	private Expediente_Validation__c expedienteValidation;
	Map<String, Schema.SObjectField> describeFields;

	private Id recordId; 
	private String objectType; 
	private String fieldName; 
	private final String OTHER = 'Other'; 

	private Set<String> requiredFields;
	public Set<String> missingFields;

	public SelectedDocumentValidation(String recordId, String objectType, String fieldName) {
		this.describeFields = Schema.getGlobalDescribe().get(objectType).getDescribe().fields.getMap();
		this.missingFields = new Set<String>();
		this.objectType = objectType;
		this.recordId = recordId;
		this.fieldName = fieldName;
		getRecords();
	}

	private void getRecords() {
		this.record = SObjectRepository.getRecordAllFields(this.recordId, this.objectType);
		this.requiredFields = ExpedienteValidationService.getRequredFields(this.fieldName);
	}

	public Boolean validate() {
		Boolean isValid = true;
		if (this.fieldName.equalsIgnoreCase(OTHER) || this.requiredFields.isEmpty()) {
			isValid = true;
		} else {
			for (String field : this.requiredFields) {
				if ( this.record.get(field) == null ) {
					this.missingFields.add( describeFields.get(field).getDescribe().getLabel()  );
					isValid = false;
				}
			}
		}
		return isValid;	
	}

	public String getMissindFields() {
		String fields = '';
		for (String field : this.missingFields) {
			fields += field + ', ';
		}
		fields = fields.removeEnd(', ') + '.';
		return fields;
	}
}