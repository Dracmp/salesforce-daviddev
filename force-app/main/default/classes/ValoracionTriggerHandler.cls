public class ValoracionTriggerHandler {
    
    private ValorationService.ValorationServiceInterface service =
        new ValorationService.ValorationServiceImpl();

    public void run() {

        String objectApiName = Valoracion__c.SObjectType.getDescribe().getName();

        sObject_Trigger_Setting__mdt cfg =
          [SELECT Bypass_Execution__c,
                  Required_Permission__c
           FROM sObject_Trigger_Setting__mdt
           WHERE Object_API_Name__c = :objectApiName
           LIMIT 1];

        if (cfg.Bypass_Execution__c) {
            return;
        }

        String permiso = cfg.Required_Permission__c;
        if (String.isNotBlank(permiso)
            && !Schema.sObjectType.Valoracion__c.isAccessible()) {
            return;
        }

        if (Trigger.isBefore && Trigger.isInsert) {
            service.valorationRoundRobin(Trigger.new);
        }
    }
}