@IsTest
private class ValoracionTriggerHandlerTest {
    private static ValoracionTriggerHandler handler = new ValoracionTriggerHandler();

    @isTest
    static void testOnBeforeInsert() {
        List<Valoracion__c> newValoracion = new List<Valoracion__c>();
        for (Integer i = 0; i < 2; i++) {
            newValoracion.add(new Valoracion__c(Name = 'Before' + i));
        }
        Test.startTest();
            insert newValoracion;
        Test.stopTest();
    }
}