@isTest
private class CalculatorInterviewTriggerTest {
    @testSetup
    static void setup() {
        CalculatorInterview__c interview = new CalculatorInterview__c();
        insert interview;
    }

    @isTest
    static void recordUpdateTest() {
        List<CalculatorInterview__c> interviews = new List<CalculatorInterview__c>([
            SELECT Id FROM CalculatorInterview__c
        ]);

        interviews[0].Nombre__c = 'Matt';
        interviews[0].Apellidos__c = 'Murdock';
        interviews[0].Email__c = 'abogado.defensor@gmail.com';

        update interviews;
    }
}