@isTest
private class CipDatosPersonalesControllerTest {
    @isTest
    static void testFindDuplicateEmail_NotFound() {
        Map<String, Object> result = CipDatosPersonalesController.findDuplicateEmail('notfound@example.com');
        System.assertEquals(false, result.get('found'), 'No se debe encontrar duplicado para email inexistente');
    }
    
    @isTest
    static void testFindDuplicateEmail_WithOpportunity() {
        Account acc = new Account(
            FirstName = 'Test',
            LastName = 'Dup',
            PersonEmail = 'dup@example.com'
        );
        insert acc;
        
        Valoracion__c val = new Valoracion__c(
        	Name = 'Test');
        
        insert val;
        
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = acc.Id,
            StageName = 'Prospecting', 
            Type = 'IP',
            CloseDate = Date.today().addDays(10),
            Valoration__c = val.id
        );
        insert opp;
        
        Map<String, Object> result = CipDatosPersonalesController.findDuplicateEmail('dup@example.com');
        System.assertEquals(true, result.get('found'), 'Debe encontrar duplicado');
    }
    
    @isTest
    static void testFindDuplicateEmail_NoOpportunity() {
        Account acc = new Account(
            FirstName = 'Test',
            LastName = 'Dup2',
            PersonEmail = 'dup2@example.com'
        );
        insert acc;
        
        Map<String, Object> result = CipDatosPersonalesController.findDuplicateEmail('dup2@example.com');
        System.assertEquals(true, result.get('found'), 'Debe encontrar duplicado');

    }
}