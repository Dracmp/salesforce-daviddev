public without sharing class CipSituacionActualController {

    private static LaborSituationDetailService.ILaborSituationDetailService laborSituationDetailService = new LaborSituationDetailService.LaborSituationDetailServiceImpl();
    
    public class LaborSituationDetailDTO {
        @AuraEnabled public String contingencia {get;set;}
        @AuraEnabled public Date fechaBajaMedica {get;set;}
        @AuraEnabled public Date fechaParo {get;set;}
        @AuraEnabled public Date probablyDate {get;set;}
        @AuraEnabled public String type {get;set;}
        @AuraEnabled public Boolean active {get;set;}
        @AuraEnabled public Id interview {get;set;}
    }   
 
    @AuraEnabled
    public static Map<String, Object> createLaborSituationDetail (LaborSituationDetailDTO laborSituationDTO ){

        Map<String, Object> resultMap = new Map<String, Object>();
        try {
            LaborSituationDetail__c laborSituation = new LaborSituationDetail__c();
            laborSituation.Respuestas_Calculadora__c = laborSituationDTO.interview;
            laborSituation.Contingencia__c = laborSituationDTO.contingencia;
            
            Map<String, String> contingenciaMap = new Map<String, String>{
                '01' => 'Accidente de trabajo',
                '02' => 'Accidente No Laboral',
                '03' => 'Enfermedad común',
                '04' => 'Enfermedad profesional'
            };
            
            if (contingenciaMap.containsKey(laborSituationDTO.Contingencia)) {
                laborSituation.Contingencia__c = contingenciaMap.get(laborSituationDTO.Contingencia);
            }

            laborSituation.Active__c = laborSituationDTO.active;
            
            if(laborSituationDTO.type == 'bajaMedica'){
                laborSituation.Type__c = 'Baja médica';
                laborSituation.Name = laborSituation.Type__c +' - ' + laborSituationDTO.fechaBajaMedica.format();
                laborSituation.InitialDate__c = laborSituationDTO.fechaBajaMedica;
                laborSituation.ProbablyDate__c = laborSituationDTO.probablyDate;
                resultMap =  laborSituationDetailService.createLaborSituationBajaMedica(laborSituation);
            }else if (laborSituationDTO.type == 'trabajando'){
                laborSituation.Type__c = 'Alta';
                laborSituation.Name =  laborSituation.Type__c +' - ' + Date.today().format();
                resultMap =  laborSituationDetailService.createLaborSituationTrabajando(laborSituation);
            }else if (laborSituationDTO.type == 'paro'){
                laborSituation.Type__c = 'Desempleo';
                laborSituation.Name = laborSituation.Type__c +' - ' + laborSituationDTO.fechaParo.format();
                laborSituation.InitialDate__c = laborSituationDTO.fechaParo;
                resultMap = laborSituationDetailService.createLaborSituationParo(laborSituation);
            }
           
        } catch (Exception e) {
            throw new AuraHandledException('Error in createDisease: ' + e.getMessage());
        }

        return resultMap;
    }
}