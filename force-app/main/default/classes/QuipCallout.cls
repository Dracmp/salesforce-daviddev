public with sharing class QuipCallout {

    private static final String BASE_URL = 'https://platform.quip.com/1/';
    private static final String ADD_TO = 'threads/add-members?thread_id=';
    private static final String NEW_DOC = 'threads/new-document?content=';
    private static final String THREADS = 'threads/';
    public static final String CHILDREN = 'children';
    private static final String FOLDERS = 'folders/';
    private static final String THREADS_IDS = 'threads/?ids=';
    private static final String MEMBERS_IDS = '&member_ids=';
    private static final String REMOVE = 'threads/delete?thread_id=';

    public static final String ACCOUNT_TYPE = 'Account';
    public static final String OPPORTUNITY_TYPE = 'Opportunity';
    public static final String CASERECORD_TYPE = 'CaseRecord__c';

    private static QuipOauth__c oauth = QuipOauth__c.getOrgDefaults();

    public static Map<String, String> getOptions(SObject record) {
        Map<String, String> response = getFolderContent(
            QuipFolder.getFolderId(record, oauth)
        );
        return getSeveralThreads( response.get(CHILDREN) );
    }

    public static Map<String, String> getThread(String threadId) {
        return quipAction(BASE_URL + THREADS + threadId, Util.HTTP_GET, false);
    }

    public static Map<String, String> getSeveralThreads(String commaSeparatedThreadIds) {
        return quipAction(BASE_URL + THREADS_IDS + commaSeparatedThreadIds, Util.HTTP_GET, true);
    }

    public static Map<String, String> createThread(String content) {
        return quipAction(BASE_URL + NEW_DOC + content, Util.HTTP_POST, false);
    }

    public static Map<String, String> addToSaved(String threadId) {
        return quipAction(BASE_URL + ADD_TO + threadId + MEMBERS_IDS + getUserFolder(), Util.HTTP_POST, false);
    }

    private static String getUserFolder() {
        User currentUser = [
            SELECT Id, Quip_Private_Folder__c
            FROM User 
            WHERE Id =: UserInfo.getUserID()
        ];
        if ( String.isBlank(currentUser.Quip_Private_Folder__c) ) {
            return oauth.SavedDocsFolder__c;
        } else {
            return currentUser.Quip_Private_Folder__c;
        }
    }

    public static Map<String, String> removeFromSaved(String threadId) {
        return quipAction(BASE_URL + REMOVE + threadId, Util.HTTP_POST, false);
    }

    public static Map<String, String> getFolderContent(String folderId) {
        return quipAction(BASE_URL + FOLDERS + folderId, Util.HTTP_GET, false);
    }

    private static Map<String, String> quipAction(String endpoint, String method, Boolean isMultiple) {
        system.debug('End Point :: ' + endpoint + '  Method :: ' + method);
        Http http = new Http();
        HttpRequest request = getRequest(method);
        request.setEndpoint(endpoint);
        if (endpoint.length() > 15000) {
            return manageLongURI(request, endpoint);
        } else {
            HttpResponse response = http.send(request);
            if (isMultiple) {
                return QuipResponse.getTitleById(response.getBody(), Quip.TITLE, Quip.ID);
            } else {
                return QuipResponse.getQuipThread(response.getBody());
            }      
        }
    }

    private static Map<String, String> manageLongURI(HttpRequest request, String endpoint) {
        Integer parts = Integer.valueOf((Decimal.valueOf(endpoint.length()) / 15000).round(System.RoundingMode.CEILING));
        Integer position = 0;
        String threadID = '';
        Boolean isFirst = true;
        String resp;
        for (Integer i = 0; i < parts; i++) {
            Integer loc = endpoint.length() >= (position + 15000) ? position + 15000 : endpoint.length();
            if (isFirst) {
                request.setEndpoint(endpoint.substring(position, loc));
                Http http = new Http();
                HttpResponse response = http.send(request);
                threadID = QuipResponse.getQuipThread(response.getBody()).get('id');
                position = position + 15000;
                isFirst = false;
            } else {
                request.setEndpoint('https://platform.quip.com/1/threads/edit-document');
                request.setHeader('Content-Type', 'application/x-www-form-urlencoded');
                request.setBody('thread_id=' + EncodingUtil.urlEncode(threadID, 'UTF-8') + '&content=' + EncodingUtil.urlEncode(endpoint.substring(position, loc).replaceAll( '%20', ' '), 'UTF-8'));
                Http http = new Http();
                HttpResponse response = http.send(request);
                resp = response.getBody();
            }
        }
        return QuipResponse.getQuipThread(resp);
    }

    private static HttpRequest getRequest(String method) {
        HttpRequest request = new HttpRequest();
        request.setHeader('Authorization', 'Bearer ' + oauth.OauthToken__c);
        request.setHeader('Content-type', 'application/json');
        request.setTimeout(120000);
        request.setMethod(method);
        return request;
    }
}