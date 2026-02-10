public class MetadataGetter {

	/**
	* This method instantiates a custom metadata record of type MyCustomMetadataType__mdt
	* and sets the DeveloperName to the input String.
	* Note that the record is not inserted into the database,
	* and would not be found by a SOQL query.
	*/
	public static ValidatedIdTemplate__mdt getCustomMetadataRecord() {
		ValidatedIdTemplate__mdt mtd = new ValidatedIdTemplate__mdt();
		mtd.IsActive__c = true;
		mtd.Page__c = 1.0;
		mtd.PosX__c = 1.0;
		mtd.PosY__c = 1.0;
		mtd.SizeX__c = 1.0;
		mtd.SizeY__c = 1.0;
		mtd.VisualforcePageName__c = 'SampleValidatedIdTemplate';
		mtd.DeveloperName = 'SampleTemplate';
		return mtd;
	}

	/**
	 * This method retrieves a custom metadata record, changes a field, and returns it
	 * to the caller. Note that the changed record is not updated in the database.
	 */
	public static ValidatedIdTemplate__mdt getChangedCustomMetadataRecord() {
		ValidatedIdTemplate__mdt mtd = [SELECT Id, DeveloperName from ValidatedIdTemplate__mdt LIMIT 1];
		mtd.IsActive__c = true;
		mtd.Page__c = 1.0;
		mtd.PosX__c = 1.0;
		mtd.PosY__c = 1.0;
		mtd.SizeX__c = 1.0;
		mtd.SizeY__c = 1.0;
		mtd.VisualforcePageName__c = 'SampleValidatedIdTemplate';
		mtd.DeveloperName = 'SampleTemplate';
		return mtd;
	}
}