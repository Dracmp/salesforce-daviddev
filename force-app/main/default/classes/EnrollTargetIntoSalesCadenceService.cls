/* 
* DEPRECADA DESDE: 13/11/2025
*/
public without sharing class EnrollTargetIntoSalesCadenceService {

    @future(callout=true)
    public static void enrollAccounts(Set<Id> accountIds) {
        // Método obsoleto - no hace nada
        return;
    }
    
    @future(callout=true)
    public static void enrollOpportunities(Set<Id> opportunityIds) {
        // Método obsoleto - no hace nada
        return;
    }
    
    @future(callout=true)
    public static void unenrollOpportunities(Set<Id> opportunityIds) {
        // Método obsoleto - no hace nada
        return;
    }
}