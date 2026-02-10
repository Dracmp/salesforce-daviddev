public class IpcService {
    @AuraEnabled
    public static List<Ipc__c> getPricesIndexes(Date endDate, Integer years) {
        if (endDate == null || years == null || years <= 0) {
            return new List<Ipc__c>();
        }

        return new List<Ipc__c>([
            SELECT Id, Mes__c, Anyo__c, Valor__c
            FROM Ipc__c
            WHERE PrimerDiaMes__c <= :endDate
            ORDER BY PrimerDiaMes__c DESC
            LIMIT :years * 12
        ]);
    }
}