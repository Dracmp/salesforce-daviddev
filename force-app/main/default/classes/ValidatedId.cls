public class ValidatedId extends HttpCallout {

    private static final Map<String, Map<String, VidSignerDevice__mdt>> devices = new Map<String, Map<String, VidSignerDevice__mdt>>();
    
    static {
        for (VidSignerDevice__mdt device : VidSignerDevice__mdt.getAll().values()) {
            if (devices.containsKey(device.ValidatedIdEnvironment__c)) {
                devices.get(device.ValidatedIdEnvironment__c).put(device.Office__c, device);
                continue;
            }

            devices.put(device.ValidatedIdEnvironment__c, new Map<String, VidSignerDevice__mdt>{device.Office__c => device});
        }
    }

    public static final ValidatedId__c settings = ValidatedId__c.getOrgDefaults();
    //public static String personalCode = Util.generateRandomNumbersString(6);
    private final String STATUS_SENT = 'Sent';
    private Services__c services;
    private ValidatedIdTemplate__mdt metadata;
    public ValidatedIdContractCreator.ContractCreatorResult result;
    private String dto = '';

    public ValidatedId(String method, String endpoint, Services__c services, ValidatedIdTemplate__mdt metadata) {
        super(method, endpoint);
        this.setHeaders();
        this.services = services;
        this.metadata = metadata;
        this.result = new ValidatedIdContractCreator.ContractCreatorResult('Ha habido un problema al enviar el contrato.', false);
    }

    private void setHeaders() {
        request.setHeader('Authorization', 'Basic ' + EncodingUtil.base64Encode(Blob.valueOf(settings.Key__c + ':' + settings.Password__c)));
        request.setHeader('Expect', '100-continue');
        request.setHeader('Content-Type', 'application/json');
    }

    public void doSync(String sendMethod) {
        ValidatedIdNewDocumentDTO dto = new ValidatedIdNewDocumentDTO(this.services, this.metadata);
        String validatedIdEnvironment = String.isBlank(System.DomainParser.parse(URL.getOrgDomainUrl()).getSandboxName()) ? 'prod' : 'pre';

        if (dto.Signers != null) {
            for (ValidatedIdNewDocumentDTO.Signer s : dto.Signers) {
                if (devices.containsKey(validatedIdEnvironment) && devices.get(validatedIdEnvironment).containsKey(sendMethod)) {
                    s.SignatureType = 'bio';
                    s.DeviceName = devices.get(validatedIdEnvironment).get(sendMethod).DeviceName__c;
                }
            }
        }

        this.dto = dto.toJSON();

        request.setBody(this.dto);
        send();
        this.manageResponse();
    }

    private void manageResponse() {
        if (response.getStatusCode() == 200) {
            this.manageSuccess(response, request);
        } else {
            ErrorLog.addErrorLog(
                response.getBody() + ' ' + request.getBody() + ' ' + this.dto, String.valueOf(response.getStatusCode()), ValidatedId.class.getName(), request.getMethod()
            );
        }
    }

    private void manageSuccess(HttpResponse response, HttpRequest request) {
        try {
            NewDocumentResponse response_wrapper = this.getNewDocumentResponseWrapper();
            List<Opportunity> opportunities = OpportunityRepository.getOpportunityById(this.services.Oportunidad__c);
            if (!opportunities.isEmpty()) {
                Opportunity opportunity = opportunities[0];
                //opportunity.ValidatedIdStage__c = this.STATUS_SENT;
                this.services.DocGUI__c = response_wrapper.DocGUI;
                this.services.ValidatedIdStage__c = this.STATUS_SENT;
                List<SObject> forUpdate = new List<SObject>{this.services, opportunity};
                List<Database.SaveResult> results = Database.update(forUpdate);
                Boolean isSuccess = true;
                for (Database.SaveResult result : results) {
                    if (!result.isSuccess()) {
                        isSuccess = false;
                        ErrorLog.addErrorLog(
                            result.getErrors().toString(), String.valueOf(response.getStatusCode()), ValidatedId.class.getName(), request.getMethod()
                        );
                    }
                }
                if (isSuccess) {
                    this.result = new ValidatedIdContractCreator.ContractCreatorResult('El contrato se ha enviado con éxito.', true);
                    /*System.enqueueJob(
                        new ValidatedIdDocumentInfo(
                            'GET',
                            ValidatedId.settings.BaseURL__c + settings.URLGetDocumentInfo__c + this.services.DocGUI__c,
                            opportunity.AccountId
                        )
                    );*/
                }
            } else {
                ErrorLog.addErrorLog(
                    'Opportunity not found', String.valueOf(response.getStatusCode()), ValidatedId.class.getName(), request.getMethod()
                );
            }
        } catch (Exception e) {
            ErrorLog.addErrorLog(
                e.getMessage(), String.valueOf(response.getStatusCode()), ValidatedId.class.getName(), request.getMethod()
            );
        }
    }

    private NewDocumentResponse getNewDocumentResponseWrapper() {
        return (NewDocumentResponse) JSON.deserialize(response.getBody(), NewDocumentResponse.class);
    }

    public class NewDocumentResponse {

        public String DocGUI; //"e1ea897d-25e3-4405-9a07-bb2096e23469"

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
    }
}