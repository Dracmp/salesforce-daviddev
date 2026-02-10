public class QuipTemplateEditor {

	public static String editContent(String content, Map<String, String> edits) {
		String result;
		for (String key : edits.keySet()) {
			String formated;
			try {
				Datetime datefield = Datetime.valueOf(edits.get(key));
				formated = datefield.format('dd/MM/yyyy');
			} catch(Exception e) {
				if ( edits.get(key) != null  ) {
					formated = edits.get(key);
				} else {
					formated = '';
				}
			}
			if (result == null) {
				result = content.replaceAll('(?i)' + key, formated);
			} else {
				result = result.replaceAll('(?i)' + key, formated);
			}
		}
		String contentUrlReady;
		if (result == null) {
			contentUrlReady = removeGreaterLessThanChars(removeSpaces(content));
		} else {
			contentUrlReady = removeGreaterLessThanChars(removeSpaces(result));
		}
		return contentUrlReady; 
	}

	public static String removeSpaces(String result) {
		if (result != null) {
			return result.replaceAll( '\\s+', '%20');
		} else {
			return '';
		}
	}

	public static String removeGreaterLessThanChars(String input) {
		String contentNoLeftChars = input.replaceAll( '\\[\\[', '');
		String contentNoRightOrLeftChars = contentNoLeftChars.replaceAll('\\]\\]', '');
		return contentNoRightOrLeftChars;
	}
}