public class Cases {
    public class SetPremiumOwner implements TriggerAction.BeforeInsert, TriggerAction.BeforeUpdate {
        public void beforeInsert(List<Case> newList) {
            CaseService.setOwner(newList);
        }

        public void beforeUpdate(List<Case> newList, List<Case> oldList) {
            CaseService.setOwner(newList);
        }
    }

    public class SetPremiumOwnerAfterInsert implements TriggerAction.AfterInsert {
        public void afterInsert(List<Case> newList) {
            CaseService.setOwner(newList);
        }
    }
}