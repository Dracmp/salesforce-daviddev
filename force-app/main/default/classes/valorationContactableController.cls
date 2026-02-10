public with sharing class valorationContactableController {
    @AuraEnabled(cacheable=true)
    public static String fetchCreatedDate(Id valoracionId) {
        System.debug('Iniciando fetchCreatedDate con valoracionId: ' + valoracionId);

        if (String.isEmpty(valoracionId)) {
            System.debug('Lanzando IllegalArgumentException con mensaje: Invalid Valoracion Id');
            throw new IllegalArgumentException('Invalid Valoracion Id');
        }

        Valoracion__c valoracion = [
            SELECT CreatedDate
            FROM Valoracion__c
            WHERE Id = :valoracionId
            LIMIT 1
        ];

        System.debug('Fecha de creación recuperada: ' + valoracion.CreatedDate);

        return valoracion.CreatedDate.format('yyyy-MM-dd\'T\'HH:mm:ss.SSSZ');
    }
}