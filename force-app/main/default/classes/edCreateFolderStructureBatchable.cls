/* **************************************************************************
* Copyright © 2015-2022, Neilon Technologies LLP.
* All rights reserved
*
* Controller Class: edCreateFolderStructureBatchable
* Created by Suresh Meghnathi: 12/06/2022
*
* -This is batchable class to create folder structure.

* - Modifications:
* - Suresh Meghnathi, 12/06/2022 – Initial Development
************************************************************************** */
public class edCreateFolderStructureBatchable implements Database.Batchable<sObject>{
    // Query string to get records
    public String query;
    
    public edCreateFolderStructureBatchable(String query){
        this.query = query;
    }
    
    public Database.QueryLocator start(Database.BatchableContext BC){
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext BC, List<sObject> scope){
        // Record ids to create folder structure
        Set<Id> recordIds = new Set<Id>();
        
        for(sObject record : scope){
            recordIds.add(record.Id);
        }
        
        // Create folder structure
        if(!recordIds.isEmpty()){
            edCreateFolderStructureBatchable.createFolderStructure(recordIds);
        }
    }
    
    public void finish(Database.BatchableContext BC){
    }
    
    /*
    *   Purpose:    Create folder structure for parent records
    *   Parameters: 
    *   UnitTests:  
    */
    public static void createFolderStructure(Set<Id> parentIds){
        // Create folder structure
        if(!parentIds.isEmpty()){
            NEILON.apGlobalUtils.buildFolderArchitecture(parentIds);
        }
    }
}