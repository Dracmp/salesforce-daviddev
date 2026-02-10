/* **************************************************************************
* Controller Class: edCustomFileUploadController
* Created by Suresh Meghnathi, 15/06/2022
*
* This is the conroller for custom S3 file upload.

* - Modifications:
* - Suresh Meghnathi, 15/06/2022 – Initial Development
************************************************************************** */
public class edCustomFileUploadController {
    /**************************************************************************
       Purpose: This method is used to get the folder
       Returns: 
       Throws [Exceptions]: 
    ****************************************************************************/
   	@AuraEnabled
    public static String getFolder(){
    	return edLightningFileExplorerCommunity.getRecordHomeFolder();
    }
}