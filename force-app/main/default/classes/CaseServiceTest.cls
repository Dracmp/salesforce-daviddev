/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 10-03-2023
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@isTest
private class CaseServiceTest {

    @testSetup static void setup() {
        Case c = new Case(
            SuppliedName = 'Matt Murdock',
            SuppliedEmail = 'matty@gmail.com'
        );

        insert c;
    }

    @isTest static void createPersonAccountFromCaseTest() {
        List<Case> cases = new List<Case>([SELECT Id FROM Case]);
        System.assertEquals(1, cases.size());
    }
}