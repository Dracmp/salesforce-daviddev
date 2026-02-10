public with sharing class Handler_Lead {
    private static Set<Id> processedIds;  
    private Boolean isExecuting;

/**
* Constructor 
*/
    public Handler_Lead(Boolean isExecuting){
        this.isExecuting = isExecuting; 
        if(processedIds == null){
            processedIds = new Set<Id>();
        }  
    }
/**************************************************************************************************************************************************
**********************************************    BEFORE      ***************************************************
***************************************************************************************************************************************************/
    //BEFORE INSERT
    public void onBeforeInsert(List<Lead> triggerNew){
    
    }
    
    //BEFORE UPDATE
    public void onBeforeUpdate(List<Lead> triggerOld , List<Lead> triggerNew , Map<Id,Lead> triggerOldMap , Map<Id,Lead> triggerNewMap){
        
    }
    //BEFORE DELETE
    public void onBeforeDelete(List<Lead> triggerOld , Map<Id,Lead> triggerOldMap){
    }
/**************************************************************************************************************************************************
**********************************************    AFTER   ***************************************************
***************************************************************************************************************************************************/
    //AFTER INSERT
    public void onAfterInsert(List<Lead> triggerNew , Map<Id,Lead> triggerNewMap){
        //convertLeads(triggerNew);
    }
    //AFTER UPDATE
    public void onAfterUpdate(List<Lead> triggerOld , List<Lead> triggerNew , Map<Id,Lead> triggerOldMap , Map<Id,Lead> triggerNewMap){
        //Recursivity control. Please add inside this IF any method that should NOT be executed more than once. 
        if(mustBeExecuted(triggerNewMap.keySet())){
        }
    }
    //AFTER DELETE
    public void onAfterDelete(List<Lead> triggerOld , Map<Id,Lead> triggerOldMap){
    }
    //AFTER UNDELETE
    public void onAfterUndelete(List<Lead> triggerNew){
    }

    /*
    *  Identify whether a trigger event must be executed or not. 
    */
    private Boolean mustBeExecuted(Set<Id> ids){
        //In a Before context we have to verify that these IDS have not been processed yet But not add them to the Set or the after won't fire. 
        if(Trigger.isBefore){
            if(processedIds.containsAll(ids)){
                return false; //If set contains Ithese DS then it run on an After in a previous execution within the same context.  
            }else{
                return true;
            } 
        }else{
            if(!processedIds.containsAll(ids)){
                processedIds.addAll(ids); 
                return true;  
            }else{
                return false;
            }
        } 
    }
//##############################################################################################################################################################################################
//############################################################################ BUSINESS METHODS ################################################################################################
//##############################################################################################################################################################################################
    public enum TriggerCont {isINSERT,isUPDATE,isDELETE,isUNDELETE}
    
    private static final LeadStatus CONVERTED_STATUS = [SELECT Id, MasterLabel FROM LeadStatus WHERE IsConverted = TRUE LIMIT 1];
    
   /* public void convertLeads(List<Lead> triggerNew){
    
        List<Database.LeadConvert> leadsToConvert = new List<Database.LeadConvert>();
        
        for(Lead lead : triggerNew){
            Database.LeadConvert leadConvert = new Database.LeadConvert();
            leadConvert.setLeadId(lead.Id);
            leadConvert.setConvertedStatus(CONVERTED_STATUS.MasterLabel);
            leadConvert.setDoNotCreateOpportunity(true);
            leadsToConvert.add(leadConvert);
        }
        
        if(!leadsToConvert.isEmpty()){
            Database.LeadConvertResult[] leadConvertsResults = Database.convertLead(leadsToConvert);
            system.debug('leadConvertsResults: ' + leadConvertsResults);
        }
    }*/
}