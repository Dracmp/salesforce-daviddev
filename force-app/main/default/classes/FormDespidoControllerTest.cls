@isTest
private class FormDespidoControllerTest {

@isTest
    static void testCreateValorationFromDespidoForm() {

            // Test Form Despido
            FormDespidoController.ValorationDTO valorationDTO = new FormDespidoController.ValorationDTO();
            valorationDTO.name = 'Test Name';
            valorationDTO.laboralSituation = 'Paro';
            valorationDTO.hiringDate = Date.today();
            valorationDTO.dismissalDate = Date.today().addDays(1);
            valorationDTO.salary = 1000;
            valorationDTO.buyerPersona = 'persona_11';

            // Call the method
            Test.startTest();
            Map<String, Object> result = FormDespidoController.createValorationFromDespidoForm(valorationDTO);
            Test.stopTest();

            // Verify the result
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(true, result.get('success'), 'Success should be true');
            System.assertNotEquals(null, result.get('valorationId'), 'Valoration Id should not be null');
    }
}