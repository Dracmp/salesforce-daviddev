public class QuipResponse {

	public static String THREAD = 'thread';
	public static String FOLDER = 'folder';
	public static String THREAD_ID = 'thread_id';

	public static Map<String, String> getQuipThread(String response) {
    	Map<String, Object> fieldMap = (Map<String, Object>)JSON.deserializeUntyped(response);
    	Map<String, String> result = new Map<String, String>(); 
		for (String key : fieldMap.keySet()) {
		 	if (key.equalsIgnoreCase(THREAD)) {
		 		Map<String, Object> thread = (Map<String, Object>) fieldMap.get(key);
		 		for (String threadKey : thread.keySet() ) {
		 			result.put(threadKey, String.valueOf(thread.get(threadKey)));
		 		}
		 	} else if (key.equalsIgnoreCase(Quip.HTML)) {
		 		String html = String.valueOf(fieldMap.get(key));
		 		result.put(Quip.HTML, html);
		 	} else if (key.equalsIgnoreCase(FOLDER)) {
		 		Map<String, Object> folder = (Map<String, Object>) fieldMap.get(key);
		 		for (String folderKey : folder.keySet() ) {
		 			result.put(folderKey, String.valueOf(folder.get(folderKey)));
		 		}
		 	} else if (key.equalsIgnoreCase(QuipCallout.CHILDREN)) {
		 		String children = '';		 		
		 		for (Object obj : (List<Object>) fieldMap.get(key)) {
		 			Map<String, Object> item = (Map<String, Object>) obj;
		 			children += String.valueOf(item.get(THREAD_ID)) + ',';
		 		}
		 		if (!String.isBlank(children)) {
			 		result.put(QuipCallout.CHILDREN, children.substring(0, children.length() - 1));
		 		}
		 	}
		}
		return result;
    }

    public static Map<String, String> getTitleById(String response, String inputKey, String inputValue) {
    	Map<String, String> result = new Map<String, String>();
    	Map<String, Object> fieldMap = (Map<String, Object>) JSON.deserializeUntyped(response);
    	Map<String, Object> serialized = (Map<String, Object>)JSON.deserializeUntyped(response);
    	if (!serialized.containsKey('error_code')) {
	    	for (String threadId : fieldMap.keySet()) {
	    		Map<String, Object> threadObj = (Map<String, Object>) fieldMap.get(threadId);
	    		for (String key : threadObj.keySet()) {
	    			if ( key.equalsIgnoreCase(THREAD) ) {
	    				Map<String, Object> threadContent = (Map<String, Object>) threadObj.get(key);
	    				result.put(String.valueOf(threadContent.get(inputKey)), String.valueOf(threadContent.get(inputValue)));
	    			}
	    		}
	    	}
    	}
    	return result;
    }
}