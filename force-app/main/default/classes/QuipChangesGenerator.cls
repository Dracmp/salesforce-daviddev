public class QuipChangesGenerator {

	public static Set<String> getTemplateFields(String input) {
		Set<String> fields = new Set<String>();
		Set<String> fieldsLowerCase = new Set<String>();
		for (Integer index = input.indexOf(Label.IdentifierLeft); index >= 0; index = input.indexOf(Label.IdentifierLeft, index + 1)) {
			Integer finish = input.indexOf(Label.IdentifierRight, index);
			if (finish == null) {
				finish = input.indexOf('&gt;&gt;', index);
			}
			String field = input.substring(index + Label.IdentifierLeft.length(), finish);
			String lowerCaseFieldame = field.toLowerCase();
			if ( !fieldsLowerCase.contains(lowerCaseFieldame) ) {
				fields.add(field);
				fieldsLowerCase.add(lowerCaseFieldame);
			}
		}
		Set<String> result = new Set<String>();
		for (String f : fieldsLowerCase) {
			result.add(getUnformatedFieldName(f));
		}
		return result;
	}

	private static String getUnformatedFieldName(String fieldName) {
		String valueWithoutFormatting = fieldName;
		if (valueWithoutFormatting.contains('<b>')) {
			valueWithoutFormatting = valueWithoutFormatting.replace('<b>', '');
			valueWithoutFormatting = valueWithoutFormatting.replace('</b>', '');
		} else if (valueWithoutFormatting.contains('<u>')) {
			valueWithoutFormatting = valueWithoutFormatting.replace('<u>', '');
			valueWithoutFormatting = valueWithoutFormatting.replace('</u>', '');
		} else if (valueWithoutFormatting.contains('<i>')) {
			valueWithoutFormatting = valueWithoutFormatting.replace('<i>', '');
			valueWithoutFormatting = valueWithoutFormatting.replace('</i>', '');
		}
		return valueWithoutFormatting;
	}

	public static Map<String, String> getChangeSetRecord(String template, Set<String> objectFields, SObject record) {
		Set<String> templateFields = QuipChangesGenerator.getTemplateFields(template);
		Map<String, String> result = new Map<String, String>();
		for (String templateField : templateFields) {
			List<String> templateFieldParsed = templateField.split('\\.');
			if (templateFieldParsed.size() == 1) {
				String fieldValue = String.valueOf(record.get(templateFieldParsed.get(0)));
				if (fieldValue != null) {
					result.put( templateField, fieldValue );
				}
			} 
			if (templateFieldParsed.size() == 2) {
				String fieldValue = String.valueOf(record.getSObject(templateFieldParsed.get(0)).get(templateFieldParsed.get(1)));
				if (fieldValue != null) {
					result.put( templateField, fieldValue );
				}
			}
		}
		return result;
	}
}