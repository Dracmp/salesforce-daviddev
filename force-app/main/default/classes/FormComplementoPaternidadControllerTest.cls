@isTest

private class FormComplementoPaternidadControllerTest {

    @isTest
    static void testCreateValorationFromComplementoPaternidadForm() {
     // Test Form Despido
     FormComplementoPaternidadController.ValorationDTO valorationDTO = new FormComplementoPaternidadController.ValorationDTO();     
     valorationDTO.name = 'Test Name';
     valorationDTO.children = '2';
     valorationDTO.buyerPersona = 'persona_11';

     // Call the method
     Test.startTest();
     Map<String, Object> result = FormComplementoPaternidadController.createValoration(valorationDTO);
     Test.stopTest();

     // Verify the result
     System.assertNotEquals(null, result, 'Result should not be null');
     System.assertEquals(true, result.get('success'), 'Success should be true');
     System.assertNotEquals(null, result.get('valorationId'), 'Valoration Id should not be null');
    }
}