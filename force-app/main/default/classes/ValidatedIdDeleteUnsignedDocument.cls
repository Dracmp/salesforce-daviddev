public without sharing class ValidatedIdDeleteUnsignedDocument {

    private static ValidatedId__c integrationSettings = ValidatedId__c.getOrgDefaults();
    private static final String HTTP_METHOD_DELETE = 'DELETE';
    private static final String HTTP_HEADER_AUTHORIZATION = 'Authorization';
    private static final String HTTP_HEADER_BASIC = 'Basic ';
    private static final Integer STATUS_CODE_DELETION_SUCCESS = 204;
    private static final Integer STATUS_CODE_EXCEPTION = 999;

    @InvocableMethod(
        label = 'Delete unsigned Validated Id contracts by GUI'
        description = 'This function will delete any document that has not been completelly signed.'
    )
    public static List<DeletionResponse> deleteUnsignedDocument(List<String> documentGUIs) {
        List<DeletionResponse> deletionResponses = new List<DeletionResponse>();
        for (String documentGUI : documentGUIs) {
            try {
                deletionResponses.add((new ValidatedIdDeleteUnsignedDocument(documentGUIs[0])).deleteUnsignedDocument());
            } catch(Exception e) {
                deletionResponses.add(new DeletionResponse(e));
                ErrorLog.stackErrorLog(
                    e.getMessage() + '\r\n' + e.getStackTraceString(),
                    null,
                    ValidatedIdGetDocument.class.getName(),
                    HTTP_METHOD_DELETE
                );
            }
        }
        ErrorLog.saveStackedLogs();
        return deletionResponses;
    }

    private String documentGUI;

    private ValidatedIdDeleteUnsignedDocument(String documentGUI) {
        this.documentGUI = documentGUI;
    }

    private DeletionResponse deleteUnsignedDocument() {
        return handleValidatedIdResponse(sendDeletionRequest());
    }

    private HTTPResponse sendDeletionRequest() {
        HttpRequest request = new HttpRequest();
        request.setEndpoint(
            integrationSettings.BaseURL__c + integrationSettings.URLGetDocument__c + this.documentGUI
        );
        request.setMethod(HTTP_METHOD_DELETE);
        request.setHeader(
            HTTP_HEADER_AUTHORIZATION,
            HTTP_HEADER_BASIC + EncodingUtil.base64Encode(Blob.valueOf(integrationSettings.Key__c + ':' + integrationSettings.Password__c))
        );
        return (new Http()).send(request);
    }

    private DeletionResponse handleValidatedIdResponse(HTTPResponse response) {
        DeletionResponse deletionResponse = new DeletionResponse(response);
        if (!deletionResponse.isSuccess) {
            ErrorLog.stackErrorLog(
                deletionResponse.message,
                String.valueOf(deletionResponse.statusCode),
                ValidatedIdGetDocument.class.getName(),
                HTTP_METHOD_DELETE
            );
        }
        return deletionResponse;
    }

    public class DeletionResponse {

        @InvocableVariable(label='Deletion Successful') public Boolean isSuccess;
        @InvocableVariable(label='Status Code') public Integer statusCode;
        @InvocableVariable(label='Status') public String status;
        @InvocableVariable(label='Message') public String message;

        public DeletionResponse(HttpResponse response) {
            this.statusCode = response.getStatusCode();
            this.status = response.getStatus();
            this.message = response.getBody();
            this.isSuccess = this.statusCode == STATUS_CODE_DELETION_SUCCESS;
        }

        private DeletionResponse(Exception e) {
            this.statusCode = STATUS_CODE_EXCEPTION;
            this.status = e.getTypeName();
            this.message = e.getMessage();
            this.isSuccess = false;
        }
    }
}