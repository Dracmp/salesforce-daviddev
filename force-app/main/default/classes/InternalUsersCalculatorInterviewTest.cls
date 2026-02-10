@isTest
private class InternalUsersCalculatorInterviewTest {

    @isTest
    static void basicCalculatorTest() {
        InternalUsersCalculatorInterview__c i = new InternalUsersCalculatorInterview__c(
            FechaNacimiento__c  = System.today().addYears(-60),
            AnyosCotizados__c   = 30,
            SueldoMensual__c    = 1200,
            NumeroPagas__c      = '12',
            Contingencia__c     = '03',
            Tipo__c             = '01'
        );

        insert i;

        List<InternalUsersCalculatorInterview__c> interviews = new List<InternalUsersCalculatorInterview__c>([
            SELECT Id, BaseReguladora__c FROM InternalUsersCalculatorInterview__c
        ]);

        Assert.areEqual(1152, interviews[0].BaseReguladora__c);
    }
}