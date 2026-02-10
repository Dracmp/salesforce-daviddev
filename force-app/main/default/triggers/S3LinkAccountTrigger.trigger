/*
*   Executed:   After insert
*   Purpose:    Create account record home folders
*/
trigger S3LinkAccountTrigger on Account (after insert) {
	if(!S3LinkUtils.isTriggerDeactivate('Account')){
        S3LinkAccountTriggerHandler objS3LinkAccountTriggerHandler = new S3LinkAccountTriggerHandler();
        if(Trigger.isInsert && Trigger.isAfter){
            objS3LinkAccountTriggerHandler.onAfterInsert(Trigger.new);
        }
    }
}