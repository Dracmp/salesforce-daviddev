@isTest
private class CaseSelectorTest {

@isTest
    public static void testGetSObjectFieldList() {
        CaseSelector caseSelector = new CaseSelector();
        List<Schema.SObjectField> fieldList = caseSelector.getSObjectFieldList();
        System.assertEquals(8, fieldList.size(), 'Fields size should be 8');
    }

@isTest
    static void testCasesSelection() {
        List<Case> caseList = [SELECT Id, Subject, Status, CreatedDate FROM Case];
        Set<Id> caseIds = new Set<Id>();
        for (Case c : caseList) {
            caseIds.add(c.Id);
        }
        Test.startTest();
        CaseSelector caseSelector = new CaseSelector();
        List<Case> selectedCases = caseSelector.selectById(caseIds);
        Test.stopTest();
        System.assertEquals(caseList.size(), selectedCases.size(), 'Size should be the same');
    }}