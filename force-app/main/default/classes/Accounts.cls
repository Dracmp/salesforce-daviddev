public class Accounts {

    public class AssignToCadence implements TriggerAction.AfterUpdate {

        public void afterUpdate(List<Account> newList, List<Account> oldList) {
            Map<Id, Account> newMap = new Map<Id, Account>(newList);

            Map<Id, AggregateResult> enrollmentsByAccount = new Map<Id, AggregateResult>([
                SELECT TargetId Id, COUNT(Id)
                FROM ActionCadenceTracker
                WHERE TargetId IN :newMap.keySet()
                GROUP BY TargetId
            ]);

            Set<Id> accountsToEnroll = new Set<Id>();

            for (Account a : oldList) {
                if (
                    a.HVS_automate__pc != newMap.get(a.Id).HVS_automate__pc &&
                    String.isNotBlank(newMap.get(a.Id).HVS_automate__pc) &&
                    !enrollmentsByAccount.containsKey(a.Id)
                ) {
                    accountsToEnroll.add(a.Id);
                }
            }

            if (!accountsToEnroll.isEmpty()) {
                EnrollTargetIntoSalesCadenceService.enrollAccounts(new Map<Id, Account>(newList).keySet());
            }
        }
    }

    public class PhonePrefix implements TriggerAction.BeforeInsert, TriggerAction.BeforeUpdate {
        public void beforeInsert(List<Account> newList) {
            AccountService.setPhonePrefix(newList);
        }

        public void beforeUpdate(List<Account> newList, List<Account> oldList) {
            AccountService.setPhonePrefix(newList);
        }
    }

    public class RoundRobinOwnerAssignment implements TriggerAction.AfterInsert {
        public void afterInsert(List<Account> newList) {
            AccountService.setOwner(new Map<Id, Account>(newList).keySet());
            TriggerBase.bypass('Account');
        }
    }

    public class NotesCharCount implements TriggerAction.BeforeInsert, TriggerAction.BeforeUpdate {
        public void beforeInsert(List<Account> newList) {
            AccountService.setNotesCharCount(newList);
        }

        public void beforeUpdate(List<Account> newList, List<Account> oldList) {
            AccountService.setNotesCharCount(newList);
        }
    }
}