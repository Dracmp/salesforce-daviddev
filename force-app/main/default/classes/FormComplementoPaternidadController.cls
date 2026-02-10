public with sharing class FormComplementoPaternidadController {
    
    private static ValorationService.ValorationServiceInterface valorationService = new ValorationService.ValorationServiceImpl();
    
    public class ValorationDTO {
        @AuraEnabled public Id opportunity { get; set; }
        @AuraEnabled public String buyerPersona { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String children { get; set; }
    }
    
    @AuraEnabled
    public static Map<String, Object> createValoration(ValorationDTO valorationDTO) {
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            Valoracion__c valoracion = new Valoracion__c(
                Name = 'Formulario Complemento Paternidad ' + Date.today().format() + ' ' + valorationDTO.name,
                Opportunity__c = valorationDTO.opportunity,
                Children__c = valorationDTO.children,
                BuyerPersona__c = valorationDTO.buyerPersona,
                Regimen_SS__c = 'Régimen General'
            );
            result = valorationService.createValorationFromForm(valoracion);
            
            if (result.get('success') == true) {
                result.put('valorationId', valoracion.Id);
            }
            
            return result;

        } catch(Exception e) {
            result.put('success', false);
            result.put('error', e.getMessage());
            return result;
        }
    }
}