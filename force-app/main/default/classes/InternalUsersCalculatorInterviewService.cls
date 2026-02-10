public class InternalUsersCalculatorInterviewService {
    public static final List<PorcentajeBaseReguladora__mdt> PORCENTAJES_BASE_REGULADORA = new List<PorcentajeBaseReguladora__mdt>(
        [
            SELECT
                Id,
                PrimerosQuinceAnyos__c,
                (
                    SELECT Id, MesInicio__c, MesFin__c, Coeficiente__c
                    FROM MesesAdicionales__r
                    ORDER BY MesInicio__c ASC
                )
            FROM PorcentajeBaseReguladora__mdt
            WHERE PeriodoAplicacionFin__c = NULL
            ORDER BY PeriodoAplicacionInicio__c ASC
            LIMIT 1
        ]
    );

    public static final List<CuantiaMaxima__mdt> CUANTIAS_MAXIMAS = new List<CuantiaMaxima__mdt>(
        [
            SELECT Id, Vigencia__c, Cuantia__c
            FROM CuantiaMaxima__mdt
            ORDER BY Vigencia__c DESC
            LIMIT 1
        ]
    );

    public static Map<Integer, Decimal> BASES_REGULADORAS_ANUALES = new Map<Integer, Decimal>{
        35000   => 1.38,
        20000   => 1.28,
        15000   => 1.17,
        13000   => 1.12,
        0       => 1.07
    };

    public static final Map<String, LimiteIngresos__mdt> CUANTIAS_MINIMAS = new Map<String, LimiteIngresos__mdt>();

    static {
        for (LimiteIngresos__mdt li : [
            SELECT
                CuantiaMinima__r.DeveloperName,
                CuantiaMensual__c
            FROM LimiteIngresos__mdt
            ORDER BY CuantiaMensual__c ASC
        ]) {
            if (CUANTIAS_MINIMAS.containsKey(li.CuantiaMinima__r.DeveloperName)) {
                continue;
            }

            CUANTIAS_MINIMAS.put(li.CuantiaMinima__r.DeveloperName, li);
        }
    }

    public static void setAge(List<InternalUsersCalculatorInterview__c> interviews) {
        Date today = System.today();
        for (InternalUsersCalculatorInterview__c i : interviews) {
            if (i.FechaNacimiento__c != null) {
                i.Edad__c = today.year() - i.FechaNacimiento__c.year();
                Integer month = today.month() - i.FechaNacimiento__c.month();
                if (month < 0 || (month == 0 && today.day() < i.FechaNacimiento__c.day())) {
                    i.Edad__c = i.Edad__c - 1;
                }
            }
        }
    }

    @AuraEnabled(cacheable=true)
    public static Decimal getAge(Date birthdate) {
        Decimal age = null;
        if (birthdate == null) {
            return age;
        }

        Date today = System.today();
        age = today.year() - birthdate.year();
        Integer month = today.month() - birthdate.month();

        if (month < 0 || (month == 0 && today.day() < birthdate.day())) {
            age = age - 1;
        }

        return age;
    }

    public static void setWorkedYears(List<InternalUsersCalculatorInterview__c> interviews) {
        for (InternalUsersCalculatorInterview__c i : interviews) {
            i.AnyosCotizados__c = 0;

            if (i.DiasCotizados__c == null) {
                return;
            }

            Integer remainderInDays = Math.mod(Integer.valueOf(i.DiasCotizados__c), 365);

            i.AnyosCotizados__c = (i.DiasCotizados__c - remainderInDays) / 365;
            i.AnyosCotizados__c += Math.floor(remainderInDays / 30.4166) / 12;
        }
    }

    public static void setCarenciaGenerica(List<InternalUsersCalculatorInterview__c> interviews) {
        for (InternalUsersCalculatorInterview__c i : interviews) {
            i.CarenciaGenerica__c = 0;
            if (i.Edad__c == null) {
                continue;
            }

            if (i.Edad__c >= 52) {
                i.CarenciaGenerica__c = 8;
                continue;
            }

            if (i.Edad__c >= 41) {
                i.CarenciaGenerica__c = (i.Edad__c - 20) / 4;
                continue;
            }

            if (i.Edad__c >= 31) {
                i.CarenciaGenerica__c = 5;
                continue;
            }

            if (i.Edad__c >= 16) {
                i.CarenciaGenerica__c = (i.Edad__c - 16) / 3;
            }
        }
    }

    public static void setRetirementAge(List<InternalUsersCalculatorInterview__c> interviews) {
        for (InternalUsersCalculatorInterview__c i : interviews) {
            if (i.AnyosCotizados__c == null || i.Edad__c == null) {
                continue;
            }

            i.EdadJubilacionOrdinaria__c = 65 - i.Edad__c + i.AnyosCotizados__c >= 38.5 ? 65 : 67;
        }
    }
    

    public static void setPorcentajeAplicable(List<InternalUsersCalculatorInterview__c> interviews) {
        if (PORCENTAJES_BASE_REGULADORA.isEmpty()) {
            return;
        }

        for (InternalUsersCalculatorInterview__c i : interviews) {
            Integer cotizacionFicticia = cotizacionFicticia(i);
            i.PorcentajeAplicable__c = 0;

            if (cotizacionFicticia >= (15 * 12)) {
                i.PorcentajeAplicable__c += PORCENTAJES_BASE_REGULADORA.get(0).PrimerosQuinceAnyos__c;
            }

            Integer mesesAdicionales = cotizacionFicticia - (15 * 12);

            for (MesesAdicionales__mdt ma : PORCENTAJES_BASE_REGULADORA.get(0).MesesAdicionales__r) {
                if (mesesAdicionales <= 0) {
                    break;
                }

                i.PorcentajeAplicable__c +=
                    Math.min(mesesAdicionales, ma.MesFin__c - ma.MesInicio__c) * ma.Coeficiente__c;
                mesesAdicionales -= Integer.valueOf(ma.MesFin__c);
            }
        }
    }

    public static void setResults(List<InternalUsersCalculatorInterview__c> interviews) {
        if (CUANTIAS_MAXIMAS.isEmpty() || CUANTIAS_MINIMAS.isEmpty()) {
            return;
        }

        for (InternalUsersCalculatorInterview__c i : interviews) {
            i.ResultadoGi__c = 0;
            i.ResultadoIpa__c = 0;
            i.ResultadoIpt__c = 0;

            if (i.BaseReguladora__c == null) {
                return;
            }

            i.ResultadoGi__c = limitAmount(
                1.45 * i.BaseReguladora__c,
                i.Edad__c,
                'GI'
            );

            i.ResultadoIpa__c = limitAmount(
                i.BaseReguladora__c,
                i.Edad__c,
                'IPA'
            );

            i.ResultadoIpt__c = limitAmount(
                (i.Edad__c > 55 ? 0.75 : 0.55) * i.BaseReguladora__c,
                i.Edad__c,
                'IPT'
            );

            Date retirementDate = i.FechaNacimiento__c.addYears(Integer.valueOf(i.EdadJubilacionOrdinaria__c));
            i.MesesParaJubilacion__c = Math.max(0, System.today().monthsBetween(retirementDate));
        }
    }

    public static void setBaseReguladora(List<InternalUsersCalculatorInterview__c> interviews) {
        for (InternalUsersCalculatorInterview__c i : interviews) {
            i.BaseReguladora__c = 0;
            if (i.Contingencia__c == null || i.SueldoMensual__c == null || i.PorcentajeAplicable__c == null || i.NumeroPagas__c == null) {
                return;
            }

            Decimal salarioAnual = i.SueldoMensual__c * Integer.valueOf(i.NumeroPagas__c);
            Decimal baseReguladoraAnual = 53946;

            for (Integer key : BASES_REGULADORAS_ANUALES.keySet()) {
                if (salarioAnual > key) {
                    baseReguladoraAnual = Math.min(baseReguladoraAnual, salarioAnual * BASES_REGULADORAS_ANUALES.get(key));
                    break;
                }
            }

            switch on i.Contingencia__c {
                when '02', '03' {
                    i.BaseReguladora__c = baseReguladoraAnual / 14 * i.PorcentajeAplicable__c / 100;
                }
                when '01', '04' {
                    i.BaseReguladora__c = baseReguladoraAnual / 12;
                }
            }
        }
    }

    public static void setBaseReguladoraAdvanced(List<InternalUsersCalculatorInterview__c> interviews) {
        for (InternalUsersCalculatorInterview__c i : interviews) {
            i.BaseReguladora__c = i.SalariesSum__c / 112;
        }
    }

    public static Integer cotizacionFicticia(InternalUsersCalculatorInterview__c interview) {
        if (
            interview.EdadJubilacionOrdinaria__c != null &&
            interview.Edad__c != null &&
            interview.AnyosCotizados__c != null
        ) {
            return 12 *
                (Integer.valueOf(interview.AnyosCotizados__c) +
                (Integer.valueOf(interview.EdadJubilacionOrdinaria__c) -
                Integer.valueOf(Math.min(interview.Edad__c, interview.EdadJubilacionOrdinaria__c))));
        }

        return 0;
    }

    public static Decimal limitAmount(Decimal amount, Decimal age, String degree) {
        Decimal minAmount = 0;
        System.debug('amount: ' + amount);

        switch on degree {
            when 'GI' {
                minAmount = CUANTIAS_MINIMAS.get('GranInvalidez')?.CuantiaMensual__c;
            }
            when 'IPA' {
                minAmount = CUANTIAS_MINIMAS.get('Absoluta')?.CuantiaMensual__c;
            }
            when 'IPT' {
                if (age > 64) {
                    minAmount = CUANTIAS_MINIMAS.get('Absoluta')?.CuantiaMensual__c;
                } else if (age > 60) {
                    minAmount = CUANTIAS_MINIMAS.get('Total')?.CuantiaMensual__c;
                } else {
                    minAmount = CUANTIAS_MINIMAS.get('TotalDerivada')?.CuantiaMensual__c;
                }
            }
        }

        return Math.max(
            Math.min(CUANTIAS_MAXIMAS.get(0).Cuantia__c * (degree == 'GI' ? 1.45 : 1), amount),
            minAmount
        );
    }

    @AuraEnabled(cacheable=true)
    public static List<InternalUsersCalculatorInterview__c> getInterviewAndSalaries(Id interviewId) {
        if (String.isBlank(interviewId)) {
            return new List<InternalUsersCalculatorInterview__c>();
        }

        return new List<InternalUsersCalculatorInterview__c>([
            SELECT
                Id,
                CarenciaGenerica__c,
                FechaHechoCausante__c,
                (
                    SELECT
                        Anyo__c,
                        BaseCotizacion__c,
                        ExternalId__c,
                        Ipc__c,
                        Month__c,
                        Salario__c
                    FROM BasesCotizacion__r
                )
            FROM InternalUsersCalculatorInterview__c
            WHERE Id = :interviewId
        ]);
    }

    @AuraEnabled
    public static void saveSalaries(List<CalculatorSalaryTable__c> salaries) {
        upsert salaries ExternalId__c;
    }
}