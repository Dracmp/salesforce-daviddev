public class InternalUsersCalculatorInterviews {
    public class SetFormulas implements TriggerAction.BeforeUpdate, TriggerAction.BeforeInsert {
        public void beforeUpdate(
            List<InternalUsersCalculatorInterview__c> newList,
            List<InternalUsersCalculatorInterview__c> oldList
        ) {
            List<InternalUsersCalculatorInterview__c> records = filterRecords(newList);

            InternalUsersCalculatorInterviewService.setAge(records);
            InternalUsersCalculatorInterviewService.setRetirementAge(records);
            InternalUsersCalculatorInterviewService.setPorcentajeAplicable(records);
            InternalUsersCalculatorInterviewService.setBaseReguladora(records);
            InternalUsersCalculatorInterviewService.setResults(records);
        }

        public void beforeInsert(List<InternalUsersCalculatorInterview__c> newList) {
            List<InternalUsersCalculatorInterview__c> records = filterRecords(newList);

            InternalUsersCalculatorInterviewService.setAge(records);
            InternalUsersCalculatorInterviewService.setRetirementAge(records);
            InternalUsersCalculatorInterviewService.setPorcentajeAplicable(records);
            InternalUsersCalculatorInterviewService.setBaseReguladora(records);
            InternalUsersCalculatorInterviewService.setResults(records);
        }

        private List<InternalUsersCalculatorInterview__c> filterRecords(
            List<InternalUsersCalculatorInterview__c> interviews
        ) {
            List<InternalUsersCalculatorInterview__c> result = new List<InternalUsersCalculatorInterview__c>();

            for (InternalUsersCalculatorInterview__c i : interviews) {
                if (i.Tipo__c == '01') {
                    result.add(i);
                }
            }

            return result;
        }
    }

    public class SetFormulasAdvanced implements TriggerAction.BeforeUpdate, TriggerAction.BeforeInsert {
        public void beforeUpdate(
            List<InternalUsersCalculatorInterview__c> newList,
            List<InternalUsersCalculatorInterview__c> oldList
        ) {
            List<InternalUsersCalculatorInterview__c> records = filterRecords(newList);

            InternalUsersCalculatorInterviewService.setAge(records);
            InternalUsersCalculatorInterviewService.setWorkedYears(records);
            InternalUsersCalculatorInterviewService.setRetirementAge(records);
            InternalUsersCalculatorInterviewService.setPorcentajeAplicable(records);
            InternalUsersCalculatorInterviewService.setCarenciaGenerica(records);
            InternalUsersCalculatorInterviewService.setBaseReguladoraAdvanced(records);
            InternalUsersCalculatorInterviewService.setResults(records);
        }

        public void beforeInsert(List<InternalUsersCalculatorInterview__c> newList) {
            List<InternalUsersCalculatorInterview__c> records = filterRecords(newList);

            InternalUsersCalculatorInterviewService.setAge(records);
            InternalUsersCalculatorInterviewService.setWorkedYears(records);
            InternalUsersCalculatorInterviewService.setRetirementAge(records);
            InternalUsersCalculatorInterviewService.setPorcentajeAplicable(records);
            InternalUsersCalculatorInterviewService.setCarenciaGenerica(records);
        }

        private List<InternalUsersCalculatorInterview__c> filterRecords(
            List<InternalUsersCalculatorInterview__c> interviews
        ) {
            List<InternalUsersCalculatorInterview__c> result = new List<InternalUsersCalculatorInterview__c>();

            for (InternalUsersCalculatorInterview__c i : interviews) {
                if (i.Tipo__c == '02') {
                    result.add(i);
                }
            }

            return result;
        }
    }
}