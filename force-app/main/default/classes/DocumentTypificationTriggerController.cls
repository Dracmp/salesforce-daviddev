public without sharing class DocumentTypificationTriggerController {
    private static DocumentTypificationService.DocumentTypificationServiceInterface documentTypificationService = new DocumentTypificationService.DocumentTypificationServiceImpl();
    
    /*
    *
    *   TRIGGER EVENTS
    *
    */
    public static void afterUpdate(Map<Id, DocumentTypification__c> mapRecords, Map<Id, DocumentTypification__c> mapOldRecords) {
        checkValidatedDocuments(mapRecords, mapOldRecords);
    }

    public static void onBeforeInsert(List<DocumentTypification__c> newDocumentTypifications) {
        handleFirstValorationDocument(newDocumentTypifications);
    }
    


    /*
    *
    *   PRIVATE METHODS
    *
    */
    private static void checkValidatedDocuments(Map<Id, DocumentTypification__c> mapRecords, Map<Id, DocumentTypification__c> mapOldRecords) {
        
        Map<Id, DocumentTypification__c> mapTriggerDocuments = new Map<Id, DocumentTypification__c>();
        for(Id docId : mapRecords.keySet()) {
            if(mapRecords.get(docId).Status__c != mapOldRecords.get(docId).Status__c && mapRecords.get(docId).Status__c == DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION) {
                mapTriggerDocuments.put(docId, mapRecords.get(docId));
            }
        }
        
        DocumentTypificationTriggerHelper.checkAllDocumentsValidated(mapTriggerDocuments);
    }

    private static void handleFirstValorationDocument (List<DocumentTypification__c> newDocumentTypifications){
        documentTypificationService.handleFirstValorationDocument(newDocumentTypifications);
    }

    // Este método no se está usando
    // private static void checkVidaLaboralBasesCotizacion(Map<Id, DocumentTypification__c> mapRecords, Map<Id, DocumentTypification__c> mapOldRecords) {
    //     Map<Id, DocumentTypification__c> mapTriggerDocuments = new Map<Id, DocumentTypification__c>();
    //     for (DocumentTypification__c doc : mapRecords.values()) {
    //         if (doc.Status__c != mapOldRecords.get(doc.Id).Status__c && 
    //             doc.Status__c == DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION && 
    //             DocumentTypificationTriggerHelper.VALID_SEND_FILE_HEROKU.contains(doc.Type__c))
    //         {
    //             mapTriggerDocuments.put(doc.Id, doc);
    //         }
    //     }
    // }
}