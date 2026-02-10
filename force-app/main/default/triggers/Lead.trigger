trigger Lead on Lead (after delete, after insert, after undelete, after update, before delete, before insert, before update) {

	Handler_Lead handler = new Handler_Lead(Trigger.isExecuting);
	
	/***************************************************
	* BEFORE *
	****************************************************/
	if (Trigger.isBefore){
		/* INSERT */
		if (Trigger.isInsert) {
			handler.onBeforeInsert(Trigger.new); 
		}
		/* UPDATE */
		if(Trigger.isUpdate){
			handler.onBeforeUpdate(Trigger.old , Trigger.new , Trigger.OldMap , Trigger.NewMap); 
		}
		/* DELETE */
		if(Trigger.isDelete){
			handler.onBeforeDelete(Trigger.old , Trigger.oldMap); 
		}

	/***************************************************
	* AFTER *
	****************************************************/
	}else{
		/* INSERT */
		if(Trigger.isInsert){
			handler.onAfterInsert(Trigger.new , Trigger.newMap); 
		}
		/* UPDATE */
		if(Trigger.isUpdate){
			handler.onAfterUpdate(Trigger.old , Trigger.new , Trigger.oldMap , Trigger.newMap); 
		}
		/* DELETE */
		if(Trigger.isDelete){
			handler.onAfterDelete(Trigger.old , Trigger.oldMap); 
		}
		/* UNDELETE */
		if(Trigger.isUndelete){
			handler.onAfterUndelete(Trigger.new); 
		} 
	}
}