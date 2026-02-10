public without sharing class Events {
    private static fflib_SObjectUnitOfWork uow;

    private static fflib_SObjectUnitOfWork getUow() {
        if (Events.uow == null) {
            Events.uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType> {
                    Account.SObjectType,
                    Opportunity.SObjectType
                }
            );
        }

        return Events.uow;
    }

    public class SetContractData implements TriggerAction.AfterInsert {
        public void afterInsert(List<Event> newList) {
            EventService.updateAccountsForNewContracts(
                new Map<Id, Event>(filterRecords(newList))
            );

            EventService.insertContractsData(
                new Map<Id, Event>(filterRecords(newList))
            );
        }

        private List<Event> filterRecords(List<Event> events) {
            List<Event> result = new List<Event>();

            for (Event e : events) {
                if (meetsEntryCriteria(e)) {
                    result.add(e);
                }
            }

            return result;
        }

        private Boolean meetsEntryCriteria(Event e) {
            return (
                !e.Subject.contains('Canceled') && (
                    e.Subject.contains('PREM30') ||
                    e.Subject.contains('Compatibilidad incapacidad con trabajo') ||
                    e.Subject.contains('Expediente revisión de oficio') ||
                    e.Subject.containsIgnoreCase('Consultoría privada') ||
                    e.Subject.contains('PREM40') ||
                    e.Subject.contains('ECP03') ||
                    e.Subject.contains('EC02') ||
                    e.Subject.contains('E01') ||
                    e.Subject.contains('Estudio y cálculo de jubilación') ||
                    e.Subject.contains('Estudio, cálculo y presentación de jubilación') ||
                    e.Subject.contains('Estudio de jubilación')
                )
            );
        }
    }

    public class InitialAssessment implements TriggerAction.BeforeInsert, TriggerAction.AfterInsert {
        public void beforeInsert(List<Event> newList) {
            EventService.linkOpportunities(filterRecords(newList), Events.getUow());
        }

        public void afterInsert(List<Event> newList) {
            Events.getUow().commitWork();
        }

        private List<Event> filterRecords(List<Event> events) {
            List<Event> result = new List<Event>();

            for (Event e : events) {
                if (meetsEntryCriteria(e)) {
                    result.add(e);
                }
            }

            return result;
        }

        private Boolean meetsEntryCriteria(Event e) {
            return (
                !e.Subject.startsWith('Llamada Premium') && (
                    e.Subject.contains('Visita con abogado') ||
                    e.Subject.contains('Visita complemento paternidad') ||
                    e.Subject.contains('Visita despido') ||
                    e.Subject.contains('PREB') ||
                    e.Subject.contains('PREM') ||
                    e.Subject.contains('TELB') ||
                    e.Subject.contains('TELM') ||
                    e.Subject.contains('TELR') ||
                    e.Subject.contains('PHOB') ||
                    e.Subject.contains('PHOM') ||
                    e.Subject.contains('PHOR')
                )
            );
        }
    }

    public class HighVelocitySales implements TriggerAction.AfterInsert {
        public void afterInsert(List<Event> newList) {
            EventService.setHighVelocitySalesFieldOnParentAccount(newList);
        }
    }
}