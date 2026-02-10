@isTest
private class QuipTemplateEditorTest {

	@isTest
	static void test1() {
		Map<String,String> changes = new Map<String, String>{'Test' => 'Anton'};
		System.assertEquals('<p>Hello%20Anton</p>', QuipTemplateEditor.editContent('<p>Hello Test</p>', changes), 'Spaces removed');
	}

	@isTest
	static void emptyChangeSet() {
		Map<String,String> changes = new Map<String, String>();
		System.assertEquals('<p>Hello%20Test</p>', QuipTemplateEditor.editContent('<p>Hello Test</p>', changes), 'Should return empty string');
	}

	@isTest
	static void missingWord() {
		Map<String,String> changes = new Map<String, String>{'Absent' => 'Anton'};
		System.assertEquals('<p>Hello%20Test</p>', QuipTemplateEditor.editContent('<p>Hello Test</p>', changes), 'Absent word');
	}

	@isTest
	static void severalReplacements() {
		Map<String,String> changes = new Map<String, String>{'Test' => 'Anton', 'Hello' => 'Something'};
		System.assertEquals('<p>Something%20Anton%20Anton%20Anton%20AntonAnton</p>', QuipTemplateEditor.editContent('<p>Hello Test Test Test TestTest</p>', changes), 'Several instances of a word');
	}

	@isTest
	static void removeSpaces1() {
		System.assertEquals('', QuipTemplateEditor.removeSpaces(''), 'Empty input');
	}

	@isTest
	static void removeSpaces2() {
		System.assertEquals('o%20o%20ooo', QuipTemplateEditor.removeSpaces('o o   ooo'), 'Removing multiple spaces');
	}

	@isTest
	static void removeSpaces3() {
		System.assertEquals('ooooo', QuipTemplateEditor.removeSpaces('ooooo'), 'Empty input');
	}

	@isTest
	static void removeSpaces4() {
		String str;
		System.assertEquals('', QuipTemplateEditor.removeSpaces(str), 'String Null test');
	}

	@isTest
	static void removeSpecialChars1() {
		System.assertEquals('', QuipTemplateEditor.removeGreaterLessThanChars('[['), 'Removing special Chars');
	}

	@isTest
	static void removeSpecialChars3() {
		System.assertEquals('', QuipTemplateEditor.removeGreaterLessThanChars('[[[[]]'), 'Several special chars');
	}

	@isTest
	static void removeSpecialChars4() {
		System.assertEquals('[]', QuipTemplateEditor.removeGreaterLessThanChars('[[[]'), 'Odd number of chars');
	}
}