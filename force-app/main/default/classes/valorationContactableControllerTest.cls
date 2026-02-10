@isTest
public class valorationContactableControllerTest {
    @isTest
    static void testFetchCreatedDate() {
        // Crear datos de prueba
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Opportunity testOpportunity = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = testAccount.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today()
        );
        insert testOpportunity;

        Valoracion__c testValoracion = new Valoracion__c(
            Name = 'Test Valoracion',
            Opportunity__c = testOpportunity.Id
        );
        insert testValoracion;

        // Llamar al método y verificar el resultado
        Test.startTest();
        String createdDate = ValorationContactableController.fetchCreatedDate(testValoracion.Id);
        Test.stopTest();

        // Validar que el resultado no sea nulo y coincida con el formato ISO 8601
        System.assertNotEquals(null, createdDate, 'La fecha de creación no debería ser nula');
        System.assert(
            Pattern.matches('\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}\\.\\d{3}\\+\\d{4}', createdDate),
            'La fecha de creación debería estar en formato ISO 8601'
        );
    }

    @isTest
    static void testFetchCreatedDateInvalidId() {
        Test.startTest();
        try {
            ValorationContactableController.fetchCreatedDate(null);
            System.assert(false, 'El método debería lanzar una excepción con un ID nulo');
        } catch (Exception e) {
            // Verificar el tipo de la excepción
            System.debug('Tipo de excepción lanzada: ' + e);
            System.debug('Mensaje de la excepción: ' + e.getMessage());

            System.assert(e instanceof IllegalArgumentException, 'Se esperaba una IllegalArgumentException');

            // Verificar el mensaje exacto
            System.assertEquals('Invalid Valoracion Id', e.getMessage(),
                                'El mensaje de error debería coincidir exactamente con "Invalid Valoracion Id"');
        }
        Test.stopTest();
    }
}