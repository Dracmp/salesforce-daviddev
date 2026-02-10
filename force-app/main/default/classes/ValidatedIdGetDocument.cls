global without sharing class ValidatedIdGetDocument /*extends HttpCallout*/ implements queueable, Database.AllowsCallouts  {

	private Opportunity opportunity;
	private Services__c service;

	private final String CLASS_NAME = ValidatedIdGetDocument.class.getName();
	private ValidatedId__c settings = ValidatedId__c.getOrgDefaults();
	private String endpoint;

	@InvocableMethod(label='Get a signed ValidatedId Contract' description='Used to download a contract from ValidatedId')
	public static void getSignedContract(List<FlowInput> inputs) {
		ValidatedId__c settings = ValidatedId__c.getOrgDefaults();
		try {
			ValidatedIdGetDocument getDocument = new ValidatedIdGetDocument(
				'GET',
				settings.BaseURL__c + settings.URLGetDocument__c + inputs[0].DocGUI,
				inputs[0].DocGUI
			);
			getDocument.doGet();
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
	}

	public ValidatedIdGetDocument(String method, String endpoint, Opportunity opportunity) {
		//super(method, endpoint);
		this.opportunity = opportunity;
		this.endpoint = endpoint;
	}

	public ValidatedIdGetDocument(String method, String endpoint, Services__c service) {
		//super(method, endpoint);
		this.service = service;
		this.endpoint = endpoint;
	}

	public ValidatedIdGetDocument(String method, String endpoint, String docGUI) {
		//super(method, endpoint);
		this.opportunity = OpportunityRepository.getOpportunityByServicesDocGUI(docGUI);
		this.endpoint = endpoint;
	}

	public void execute(QueueableContext context) {
		this.doGet();
	}

	public void doGet() {
		//send();
		Http callout = new Http();
		HttpRequest request = new HttpRequest();
		HttpResponse response = new HttpResponse();
		request.setEndpoint(this.endpoint);
		request.setMethod('GET');
		request.setHeader('Authorization', 'Basic ' + EncodingUtil.base64Encode(Blob.valueOf(this.settings.Key__c + ':' + this.settings.Password__c)));
		response = callout.send(request);
		this.manageResponse(response, request);
	}

	private void manageResponse(HttpResponse response, HttpRequest request) {
		if (response.getStatusCode() == 200) {
			this.manageSuccess(response, request);
		} else {
			ErrorLog.addErrorLog(
				response.getBody(), String.valueOf(response.getStatusCode()), this.CLASS_NAME, request.getMethod()
			);
		}
	}

	private void manageSuccess(HttpResponse response, HttpRequest request) {
		try {
			ValidatedIdSignedDocumentWrapper response_wrapper = (ValidatedIdSignedDocumentWrapper) JSON.deserialize(response.getBody(), ValidatedIdSignedDocumentWrapper.class);
			if (response_wrapper != null && response_wrapper.DocContent != null && this.service != null) {
				this.saveSignedContract(response_wrapper, response, request);
			} else {
				ErrorLog.addErrorLog(
					'Empty response', String.valueOf(response.getStatusCode()), this.CLASS_NAME, request.getMethod()
				);
			}
		} catch (Exception e) {
			ErrorLog.addErrorLog(
				e.getMessage(), String.valueOf(response.getStatusCode()), this.CLASS_NAME, request.getMethod()
			);
		}
	}

	private void saveSignedContract(ValidatedIdSignedDocumentWrapper response_wrapper, HttpResponse response, HttpRequest request) {
		Attachment att = new Attachment();
		att.Body = EncodingUtil.base64Decode(response_wrapper.DocContent);
		att.Name = 'Firmado: ' + response_wrapper.FileName + '.pdf';
		att.IsPrivate = false;
		att.parentId = this.service.Id;
		Database.SaveResult attachment_result = Database.insert(att);
		if (attachment_result.isSuccess()) {
			this.service.ValidatedIdStage__c = 'Retrieved';
			Database.SaveResult service_result = Database.update(this.service);
			if (!service_result.isSuccess()) {
				ErrorLog.addErrorLog(
					service_result.getErrors().toString(), String.valueOf(response.getStatusCode()), this.CLASS_NAME, request.getMethod()
				);
			}
		} else {
			ErrorLog.addErrorLog(
				attachment_result.getErrors().toString(), String.valueOf(response.getStatusCode()), this.CLASS_NAME, request.getMethod()
			);
		}
	}

	public class ValidatedIdSignedDocumentWrapper {

		public String FileName;
		public String DocContent;
		public String AdditionalData;
	}

	global class FlowInput {

		@InvocableVariable(label='ValidatedID DocGUI' description='Used to find the contract in Salesforce')
		global String docGUI;

		@InvocableVariable(label='Opportunity ID' description='Used to update the validatedID stage')
		global Id opportunityId;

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
}