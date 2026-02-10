public class ContentDocumentRepository {

	public static ContentDocument getContentDocumentByContentVersionExternalId(String externalId) {
		try {
			return [
				SELECT
					Id
				FROM
					ContentDocument
				WHERE
					Id IN (
						SELECT
							ContentDocumentId
						FROM
							ContentVersion
						WHERE
							ValidatedIdHelper__c =: externalId
					)
				LIMIT 1
			];
		} catch (Exception e) {
			return null;
		}
	}
}