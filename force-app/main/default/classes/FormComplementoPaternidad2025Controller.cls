public with sharing class FormComplementoPaternidad2025Controller {

    @AuraEnabled
    public static Decimal calculateArrearsFromLWC(Date resolutionDate, Integer children, Decimal basePension) {
        System.debug('📩 resolutionDate = ' + resolutionDate);
        System.debug('👶 children = ' + children);
        System.debug('💰 basePension = ' + basePension);

        if (resolutionDate == null) {
            throw new AuraHandledException('La fecha de resolución es obligatoria.');
        }

        if (children == null || children < 1) {
            throw new AuraHandledException('El número de hijos debe ser mayor o igual a 1.');
        }

        Date lowerBound = Date.newInstance(2016, 1, 1);
        Date upperBound = Date.newInstance(2021, 2, 4);

        if (resolutionDate >= lowerBound && resolutionDate < upperBound) {
            return calculateArrearsInverseReval(resolutionDate, children, basePension != null ? basePension : 0);
        } else if (resolutionDate >= upperBound) {
            return calculateArrearsByYear(resolutionDate, children);
        }

        return 0;
    }

    @InvocableMethod(label='Calcular Atrasos Complemento Paternidad (Flow)')
    public static List<OutputArrears> calculateArrearsFromFlow(List<InputArrears> inputs) {
        List<OutputArrears> outputs = new List<OutputArrears>();

        for (InputArrears input : inputs) {
            Decimal result = calculateArrearsFromLWC(input.resolutionDate, input.children, input.basePension);
            OutputArrears output = new OutputArrears();
            output.arrears = result;
            outputs.add(output);
        }

        return outputs;
    }

    public class InputArrears {
        @InvocableVariable(required=true)
        public Date resolutionDate;

        @InvocableVariable(required=true)
        public Integer children;

        @InvocableVariable(required=false)
        public Decimal basePension;
    }

    public class OutputArrears {
        @InvocableVariable
        public Decimal arrears;
    }

    @AuraEnabled
    public static Id createLead(Lead lead) {
        if (String.isBlank(lead.FirstName) || String.isBlank(lead.Email)) {
            throw new AuraHandledException('Missing required fields');
        }

        lead.Status = 'Nuevo';
        lead.LeadSource = 'Form';
        lead.Rating = 'Hot';
        lead.buyerPersona__c = 'persona_16';

        

        Date lowerBound = Date.newInstance(2016, 1, 1);
        Date upperBound = Date.newInstance(2021, 2, 4);

        if (lead.ResolutionDatePaternity__c != null) {
            Integer children = Math.min(Integer.valueOf(lead.Children__c), 4);

            if (lead.ResolutionDatePaternity__c >= lowerBound && lead.ResolutionDatePaternity__c < upperBound) {
                lead.Arrears__c = calculateArrearsInverseReval(lead.ResolutionDatePaternity__c, children, lead.PensionAmount__c);
            } else if (lead.ResolutionDatePaternity__c >= upperBound) {
                lead.Arrears__c = calculateArrearsByYear(lead.ResolutionDatePaternity__c, children);
            }
        }

        insert lead;
        return lead.Id;
    }

    private static Decimal calculateArrearsByYear(Date benefitStartDate, Integer children) {
        Date today = Date.today();
        Integer startYear = benefitStartDate.year();
        Integer currentYear = today.year();

        Map<Integer, Decimal> annualAmounts = new Map<Integer, Decimal>{
            2021 => 27,
            2022 => 28,
            2023 => 30.40,
            2024 => 33.20,
            2025 => 35.90
        };

        Decimal total = 0;

        for (Integer year = startYear; year <= currentYear; year++) {
            Date yearStart = Date.newInstance(year, 1, 1);
            Date yearEnd = Date.newInstance(year, 12, 31);

            Date fromDate = (year == startYear) ? benefitStartDate : yearStart;
            Date toDate = (year == currentYear) ? today : yearEnd;

            Integer months = fromDate.monthsBetween(toDate) + 1;
            Decimal factor = (Decimal.valueOf(months) / 12) * 14;

            if (annualAmounts.containsKey(year)) {
                total += factor * annualAmounts.get(year) * children;
            }
        }

        return total.setScale(2);
    }

    private static Decimal calculateArrearsInverseReval(Date benefitStartDate, Integer children, Decimal basePension) {
        if (children < 2) return 0;

        Decimal percentage = children == 2 ? 0.05 : children == 3 ? 0.10 : 0.15;
        Integer startYear = benefitStartDate.year();
        Date endDate = Date.newInstance(2021, 2, 3);

        Map<Integer, Decimal> revals = new Map<Integer, Decimal>{
            2016 => 0.0025,
            2017 => 0.0025,
            2018 => 0.0025,
            2019 => 0.016,
            2020 => 0.009,
            2021 => 0.009,
            2022 => 0.025,
            2023 => 0.085,
            2024 => 0.038,
            2025 => 0.028
        };

        Decimal currentBase = basePension;
        Decimal total = 0;

        for (Integer year = 2025; year >= startYear; year--) {
            if (revals.containsKey(year)) {
                currentBase = currentBase / (1 + revals.get(year));
            }

            Date yearStart = Date.newInstance(year, 1, 1);
            Date yearEnd = Date.newInstance(year, 12, 31);

            Date fromDate = (year == startYear) ? benefitStartDate : yearStart;
            Date toDate = (year == endDate.year()) ? endDate : yearEnd;

            if (fromDate > toDate) continue;

            Integer months = fromDate.monthsBetween(toDate) + 1;
            Decimal mensualidad = currentBase * percentage;

            Decimal factor = (Decimal.valueOf(months) / 12) * 14;
            total += mensualidad * factor;
        }

        return total.setScale(2);
    }
}