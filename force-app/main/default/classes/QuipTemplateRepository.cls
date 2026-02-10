public with sharing class QuipTemplateRepository {

	private static final String ERROR_QUERY = 'Error getting the record.';
	private static final String NOT_FOUND = 'No template record with this name is found. Make sure you have a Quip Template record with required values and with exactly this name: ';

	public QuipTemplateRepository() {
	}

	public static QuipTemplate__c getQuipTemplateByName(String teplateName) {
		List<QuipTemplate__c> templates = new List<QuipTemplate__c>();
		if (String.isBlank(teplateName)) {
			throw new CustomException(ERROR_QUERY);
		}
		try {
			List<QuipTemplate__c> temp = [
					SELECT RequiredFields__c
					FROM QuipTemplate__c
					WHERE Name =: teplateName
				];
			templates.addAll(temp);
		} catch(Exception e) {
			throw new CustomException(ERROR_QUERY);
		}
		if (templates.isEmpty()) {
			throw new CustomException(NOT_FOUND + teplateName);
		} else {
			return templates[0];
		}
	}

	

}