public class ContentDocumentLinkService {

    public static void setAllUsersVisibility(List<ContentDocumentLink> newList) {
        for (ContentDocumentLink cdl : newList) {
            if (cdl.LinkedEntityId == null) continue;

            SObjectType sObjType = cdl.LinkedEntityId.getSObjectType();

            if (sObjType == Lead.SObjectType) {
                cdl.Visibility = 'AllUsers';
                cdl.ShareType = 'V'; 
            }
        }
    }
}