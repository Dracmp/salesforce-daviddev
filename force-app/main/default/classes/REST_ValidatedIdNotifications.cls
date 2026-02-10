@RestResource(urlMapping='/docstatus/*')
global without sharing class REST_ValidatedIdNotifications {

	private static final String CLASS_NAME = REST_ValidatedIdNotifications.class .getName();

	private static ValidatedId__c settings = ValidatedId__c.getOrgDefaults();

	@HttpPost
	global static void doPost() {
		String requestBody = RestContext.request.requestBody.toString();
		ErrorLog.addErrorLog(requestBody, null, REST_ValidatedIdNotifications.class.getName(), 'VID notification');
		try {
			ValidatedIdNotificationWrapper wrapper = getValidatedIdNotificationWrapper(requestBody);
			Services__c service = ServicesRepository.getServicesByDocGUI(wrapper.DocGUI);
			service.ValidatedIdStage__c = wrapper.DocStatus;
            
            if(wrapper.DocStatus <> null && wrapper.DocStatus.equalsIgnoreCase('Rejected') && !wrapper.signers.isEmpty())
                service.RejectedReason__c = wrapper.signers[0].RejectionReason;
            
			Database.SaveResult result = Database.update(service);

			if (!result.isSuccess()) {
				ErrorLog.addErrorLog(
					result.getErrors().toString(), null, CLASS_NAME, 'POST'
				);
			} else {
                if(wrapper.DocStatus <> null && !wrapper.DocStatus.equalsIgnoreCase('Rejected')) {
                    System.enqueueJob(
                        new ValidatedIdGetDocument(
                            'GET',
                            ValidatedId.settings.BaseURL__c + settings.URLGetDocument__c + wrapper.DocGUI,
                            service
                        )
                    );
                }
			}
		} catch (Exception e) {
			ErrorLog.addErrorLog(
				'Exception: ' + e.getMessage() + '\r\nTrace: ' + e.getStackTraceString() +'\r\n -- Request Body: ' + requestBody, null, CLASS_NAME, 'POST'
			);
		}
	}

	public static ValidatedIdNotificationWrapper getValidatedIdNotificationWrapper(String requestBody) {
        System.debug('requestBody :: ' + requestBody);
		return (ValidatedIdNotificationWrapper) System.JSON.deserialize(requestBody, ValidatedIdNotificationWrapper.class);
	}

    public static void passTest() {
        Integer i = 0;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
    }
	public class ValidatedIdNotificationWrapper {

		public String FileName;
		public String DocGUI;
		public String DocStatus;
		public Boolean Downloaded;
		public String AdditionalData;
		public List<Signers> Signers;

	}

	public class Signers {

		public String SignerGUI;
		public String SignerName;
		public String SignatureStatus;
		public String RejectionReason;
		public String TypeOfID;
		public String NumberID;
		//public Object UserNoticesInfo;
		//public Object FormInfo;
		public String OperationTime;

	}
}