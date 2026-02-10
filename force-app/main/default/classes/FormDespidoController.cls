public with sharing class FormDespidoController {

    private static ValorationService.ValorationServiceInterface valorationService = new ValorationService.ValorationServiceImpl();
   
    public class ValorationDTO {
        @AuraEnabled public Date hiringDate { get; set; }
        @AuraEnabled public Date dismissalDate { get; set; }
        @AuraEnabled public Integer salary { get; set; }
        @AuraEnabled public Id opportunity { get; set; }
        @AuraEnabled public String buyerPersona { get; set; }
        @AuraEnabled public String laboralSituation { get; set; }
        @AuraEnabled public String name { get; set; }

    }
    
    @AuraEnabled
    public static Map<String, Object> createValorationFromDespidoForm(ValorationDTO valorationDTO) {
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            Valoracion__c valoracion = new Valoracion__c(
                Name = 'Formulario Despido ' + Date.today().format() + ' ' + valorationDTO.name,
                LaboralSituation__c = valorationDTO.laboralSituation,
                Opportunity__c = valorationDTO.opportunity,
                HiringDate__c = valorationDTO.hiringDate,
                DismissalDate__c = valorationDTO.dismissalDate,
                Salary__c = valorationDTO.salary,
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