public class CalculatorSalaryTableService {
    public static void setExternalId(List<CalculatorSalaryTable__c> salaries) {
        for (CalculatorSalaryTable__c s : salaries) {
            s.ExternalId__c = String.valueOf(s.CalculatorInterviewId__c) + '_' + s.Anyo__c + '_' + s.Month__c;
        }
    }
}