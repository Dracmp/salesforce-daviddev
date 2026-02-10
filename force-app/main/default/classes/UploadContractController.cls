public without sharing class UploadContractController {

    @AuraEnabled
    public static Boolean submitApprovalProcess(Id recordId) {
        if (String.isEmpty(recordId)) {
            return false;
        }

        Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
        //req.setComments('Submitting request for approval.');
        req.setObjectId(recordId);
        Approval.ProcessResult result = Approval.process(req);
        return result.isSuccess();
    }

    @AuraEnabled
    public static void deletePreviousContract(Id recordId) {
        if (String.isEmpty(recordId)) {
            return;
        }

        List<Services__c> services = new List<Services__c>([
            SELECT Id, DocGUI__c
            FROM Services__c
            WHERE Id = :recordId
        ]);

        if (String.isNotBlank(services[0].DocGUI__c)) {
            ValidatedIdDeleteUnsignedDocument.deleteUnsignedDocument(new List<String>{services[0].DocGUI__c});
            services[0].DocGUI__c = null;
            update services[0];
        }
    }
}