public with sharing class OpportunityRepository {

	public static List<Opportunity> getOpportunityById(Id opportunityId) {
		List<Opportunity> opportunities = new List<Opportunity>();
		if (String.isBlank(opportunityId)) {return opportunities;
		}
		try {
			List<Opportunity> query = [
	            SELECT
	            	Id, OwnerId, ValidatedIdStage__c, Name, RecordType.Name, Account.Name
	            FROM
	            	Opportunity
	            WHERE
	            	Id =: opportunityId
	            LIMIT 1
	        ];
	        opportunities.addAll(query);} catch(Exception e) {
			System.debug(e.getMessage());
		}
		return opportunities;
	}

	public static Opportunity getOpportunityByServicesDocGUI(String docGUI) {
		System.debug(docGUI);
		try {
			List<Opportunity> query = [
				SELECT
					Id, ValidatedIdStage__c, OwnerId
				FROM
					Opportunity
				WHERE
					Id IN
					(
						SELECT
							Oportunidad__c
						FROM
							Services__c
						WHERE
							DocGUI__c =: docGUI
					)
				LIMIT 1
			];
			System.debug('Query Debug' + query);

			if (query != null && !query.isEmpty()) {return query[0];
			} else {
				 return null;
			}
		} catch(Exception e) {return null;}
	}
}