/* **************************************************************************
* Copyright © 2015-2022, Neilon Technologies LLP.
* All rights reserved
*
* Controller Class: S3LinkUtils
* Created by Suresh Meghnathi: 11/06/2022
*
* - This is S3-Link customization utils class.
* - Modifications:
* - Suresh Meghnathi, 11/06/2022 – Initial Development
************************************************************************** */
public class S3LinkUtils {
    
    // Set of reserved Parent Object Field API Names
    public static Set<String> RESERVED_PARENT_OBJECT_API_NAMES = new Set<String>{
    	'Account__c',
    	'Asset__c',
    	'Campaign__c',
    	'Case__c',
    	'Contact__c',
    	'Contract__c',
    	'Lead__c',
    	'Opportunity__c',
    	'Product2__c',
    	'Solution__c',
    	'User__c'
    };
        
	/*
    *   Purpose:    Pass the object api name and method will return whether trigger for that object is active or deactivate as per the custom settings.
    *   Parameters: 
    *   UnitTests:  
    */
    public static Boolean isTriggerDeactivate(String objectAPIName) {
        Map<String, NEILON__Trigger_Deactivation_Configuration__c> triggerActivationConfigurationMap = NEILON__Trigger_Deactivation_Configuration__c.getAll();
        if (triggerActivationConfigurationMap != null && triggerActivationConfigurationMap.get(objectAPIName) != null) {
            return triggerActivationConfigurationMap.get(objectAPIName).NEILON__Disabled__c;
        }
        return false;
    }
    
    /**************************************************************************
       Purpose: Get parent field API name from parent Id
       Parameters: 
       Returns: 
       Throws [Exceptions]: 
    ****************************************************************************/
	public static String getParentFieldAPIFromId(Id parentId, Boolean isForAmazonMigrationReport){
		Schema.SObjectType parentSobjectType = parentId.getSObjectType();
		String parentObjectAPIName = parentSobjectType.getDescribe().getName();
		return getParentFieldAPIFromObjectAPI(parentObjectAPIName, false, isForAmazonMigrationReport);
	}
    
    /**************************************************************************
       Purpose: Get parent field API name from parent object API name
       Parameters: 
       Returns: 
       Throws [Exceptions]: 
    ****************************************************************************/
	public static String getParentFieldAPIFromObjectAPI(String parentObjectAPIName, Boolean isSoftParent, Boolean isForAmazonMigrationReport){
		String parentFieldAPI = parentObjectAPIName;
        
        if(!isForAmazonMigrationReport){
	        // Check if we need to add namespace or not
	        String nameSpacePrefix = 'NEILON__';
	    	if(!parentObjectAPIName.contains('__c')){
				parentFieldAPI = parentObjectAPIName + '__c';
				if(!isSoftParent && !String.isBlank(nameSpacePrefix) && S3LinkUtils.RESERVED_PARENT_OBJECT_API_NAMES.contains(parentFieldAPI)){
					parentFieldAPI = nameSpacePrefix + parentFieldAPI;
				}
			} else if(!String.isBlank(nameSpacePrefix)) {
				if(S3LinkUtils.RESERVED_PARENT_OBJECT_API_NAMES.contains(parentObjectAPIName)){
					parentFieldAPI = parentObjectAPIName.substring(0, parentObjectAPIName.indexOf('__')) + '1__c';
				} else if(!parentObjectAPIName.startsWith(nameSpacePrefix)){
					Integer countsOfUnderscores = parentObjectAPIName.countMatches('__');
					if(countsOfUnderscores == 2){
						Integer indexOfFirstUnderscore = parentObjectAPIName.indexOf('__');
						parentFieldAPI = parentObjectAPIName.substring(indexOfFirstUnderscore + 2, parentObjectAPIName.length());
					}
				}
	    	}
        } else{
        	if(!parentObjectAPIName.contains('__c')){
				parentFieldAPI = parentObjectAPIName + '__c';
			} else {
				Integer countsOfUnderscores = parentObjectAPIName.countMatches('__');
				if(countsOfUnderscores == 2){
					Integer indexOfFirstUnderscore = parentObjectAPIName.indexOf('__');
					parentFieldAPI = parentObjectAPIName.substring(indexOfFirstUnderscore + 2, parentObjectAPIName.length());
				}
	    	}
        }
    	return parentFieldAPI;
	}
    
    /**********************************************************************************************************
       Purpose: This method will be used to prepare the query string from set of ids you want to check for "IN" clause. 
       Parameters:  setStringValues - List of String you are going to use in "IN" clause. 
       Returns: 	Query string for IN clause i.e  ('In Progress', 'Completed')
       Throws [Exceptions]: 
    **********************************************************************************************************/
    public static String prepareQueryStringForInClause(Set<String> setStringValues){
    	if(setStringValues.isEmpty()){
    		return '(null)';
    	}
    	String valuesInClause = '( ';
		for (String value : setStringValues){
		    valuesInClause += '\'' + String.escapeSingleQuotes(value) + '\',';
		}
		valuesInClause  = valuesInClause.substring(0, valuesInClause.length() - 1);
		valuesInClause += ')';
		return valuesInClause;
	}
    
    /**********************************************************************************************************
       Purpose: This method will be used to prepare the query string from set of ids you want to check for "IN" clause. 
       Parameters:  setIdValues - Set of Ids you are going to use in "IN" clause. 
       Returns: 	Query string for IN clause i.e  ('a0A121212114rw4', 'a0A454rere24wedq5')
       Throws [Exceptions]: 
    **********************************************************************************************************/
    public static String prepareQueryStringForInClause(Set<Id> setIdValues){
    	Set<String> setStringValue  = new Set<String>();
    	for(Id value : setIdValues){
    		if(value != null){
    			setStringValue.add(value);
    		}
    	}
    	return prepareQueryStringForInClause(setStringValue);
    }
}