/**
 * @name        ValValidationHelper
 * @description Clase auxiliar invocable para validar si se han cumplido los requisitos
 *              documentales por categoría (jurídicos y médicos) en una valoración.
 * 
 *              Se usa en Flows, tras cambiar estado de documenttypication__c a 'Validado'.,
 *              para marcar en el objeto Valoracion__c si las categorías han sido completadas.
 * 
 * @author      Campmany Abogados
 * @created     2025-05-13
 */
global with sharing class ValValidationHelper {

    // Wrapper de entrada para el método invocable
    global class ValidationRequest {
        @InvocableVariable(label='Valoración ID')
        global Id valoracionId;
    }

    // Wrapper de salida para el método invocable
    global class ValidationResponse {
        @InvocableVariable global Id valoracionId;
        @InvocableVariable global Boolean juridicosValidados;
        @InvocableVariable global Boolean medicosValidados;
        @InvocableVariable global Boolean otrosValidados;
    }

    /**
     * @name        checkCategoriaValidada
     * @description Método invocable para Flows que verifica si se han validado todos los documentos
     *              requeridos por categoría. Se considera "validado" cuando:
     *              - Jurídico: todos los documentos requeridos de esa categoría están validados.
     *              - Médico: al menos un documento de tipo 'Informe médico' con ReportType__c = 'Asistencial' está validado.
     * @param       requests Lista de valores con el Id de la Valoración.
     * @return      Lista de respuestas indicando si cada categoría ha sido validada.
     */

    @InvocableMethod(label='Validar requisitos por categoría')
    global static List<ValidationResponse> checkCategoriaValidada(List<ValidationRequest> requests) {
        List<ValidationResponse> responses = new List<ValidationResponse>();

        for (ValidationRequest req : requests) {
            ValidationResponse res = new ValidationResponse();
            res.valoracionId = req.valoracionId;

            // 1. Obtener requisitos por categoría desde helper
            List<ValAttachmentFile> docs = ValDocumentsHelper.getDocumentsForValoracion(req.valoracionId);

            Set<String> requeridosJuridicos = new Set<String>();
            Set<String> requeridosMedicos = new Set<String>();
            Set<String> requeridosOtros = new Set<String>();

            for (ValAttachmentFile doc : docs) {
                if (doc.category == 'juridico') requeridosJuridicos.add(doc.name);
                else if (doc.category == 'medico') requeridosMedicos.add(doc.name);
                else if (doc.category == 'otros') requeridosOtros.add(doc.name);
            }

            // 2. Agrupación por estado
            Map<String, Map<String, Integer>> statusByType = new Map<String, Map<String, Integer>>();

            for (AggregateResult ar : [
                SELECT Type__c tipo, Status__c estado, COUNT(Id) total
                FROM DocumentTypification__c
                WHERE Valoracion__c = :req.valoracionId
                GROUP BY Type__c, Status__c
            ]) {
                String tipo = (String) ar.get('tipo');
                String estado = (String) ar.get('estado');
                Integer total = (Integer) ar.get('total');

                if (!statusByType.containsKey(tipo)) {
                    statusByType.put(tipo, new Map<String, Integer>());
                }
                statusByType.get(tipo).put(estado, total);
            }

            // 3. Validación por categoría
            res.juridicosValidados = checkAllValidated(requeridosJuridicos, statusByType);

            // 4. Validación específica para médicos: incluye DiseaseDetail
            List<Id> diseaseIds = new List<Id>();
            for (DiseaseDetail__c d : [
                SELECT Id FROM DiseaseDetail__c WHERE Valoracion__c = :req.valoracionId
            ]) {
                diseaseIds.add(d.Id);
            }

            Boolean hayAsistencialValidado = false;

            if (!diseaseIds.isEmpty()) {
                for (DocumentTypification__c d : [
                    SELECT Id, Status__c, ReportType__c
                    FROM DocumentTypification__c
                    WHERE DiseaseDetail__c IN :diseaseIds
                    AND Type__c = 'Informe médico'
                ]) {
                    if (d.Status__c == 'Validado' && d.ReportType__c == 'Asistencial') {
                        hayAsistencialValidado = true;
                        break;
                    }
                }
            }

            res.medicosValidados = hayAsistencialValidado;
            responses.add(res);
        }

        return responses;
    }

    private static Boolean checkAllValidated(Set<String> requeridos, Map<String, Map<String, Integer>> statusByType) {
        for (String tipo : requeridos) {
            if (!statusByType.containsKey(tipo)) return false;
            Map<String, Integer> estados = statusByType.get(tipo);
            Integer validados = estados.containsKey('Validado') ? estados.get('Validado') : 0;
            Integer total = 0;
            for (Integer count : estados.values()) total += count;

            if (validados < total) return false;
        }
        return true;
    }
}