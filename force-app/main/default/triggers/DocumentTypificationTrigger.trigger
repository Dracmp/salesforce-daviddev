trigger DocumentTypificationTrigger on DocumentTypification__c (before insert, before update, after insert, after update) {

    // AFTER UPDATE
    if (Trigger.isAfter && Trigger.isInsert) {
        new DocumentTypificationService.DocumentTypificationServiceImpl()
            .handleFirstValorationDocument(Trigger.new);
    }


    // BEFORE UPDATE -- No lo usamos, antes hacía el roundrobin
    //if(Trigger.isBefore && Trigger.isInsert) {
    //    DocumentTypificationTriggerController.onBeforeInsert(Trigger.new);
    //}
}