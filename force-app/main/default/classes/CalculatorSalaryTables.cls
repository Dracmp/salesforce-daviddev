public class CalculatorSalaryTables {
    public class SetExternalId implements TriggerAction.BeforeUpdate, TriggerAction.BeforeInsert {
        public void beforeUpdate(
            List<CalculatorSalaryTable__c> newList,
            List<CalculatorSalaryTable__c> oldList
        ) {
            CalculatorSalaryTableService.setExternalId(newList);
        }

        public void beforeInsert(List<CalculatorSalaryTable__c> newList) {
            CalculatorSalaryTableService.setExternalId(newList);
        }
    }
}