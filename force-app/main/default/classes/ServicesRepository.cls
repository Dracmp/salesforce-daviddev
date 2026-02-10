public class ServicesRepository {

	public static Services__c getServicesById(Id servicesId) {
		List<Services__c> services = new List<Services__c>();
		services.addAll([
			SELECT
				Id, Oportunidad__c, Name, Oportunidad__r.Account.DNI__pc, Oportunidad__r.Account.Name,Account__r.LastName,
				Oportunidad__r.Account.PersonEmail, Oportunidad__r.Account.Phone, Oportunidad__r.Name
			FROM
				Services__c
			WHERE
				Id =: servicesId
		]);
		if (!services.isEmpty()) {
			return services[0];
		} else {
			return null;
		}
	}

	public static Services__c getServicesByDocGUI(String docGUI) {
		List<Services__c> services = new List<Services__c>();
		services.addAll([
			SELECT
				Id
			FROM
				Services__c
			WHERE
				DocGUI__c =: docGUI
		]);
		if (!services.isEmpty()) {
			return services[0];
		} else {
			return null;
		}
	}
}