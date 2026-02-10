public without sharing class ServiceService {
    private static final Map<String, Id> LEGAL_ASSISTANT_BY_LAWYER = new Map<String, Id>();
    private static final System.Domain domainInfo = System.DomainParser.parse(URL.getOrgDomainUrl());
    
    static {
        Set<String> usernames = new Set<String>();
        String suffix = domainInfo.getSandboxName();
        
        for (LegalAssistantAssignment__mdt laa : LegalAssistantAssignment__mdt.getAll().values()) {
            String username;
            if (String.isNotBlank(laa.LegalAssistantUsername__c)) {
                username = String.isBlank(suffix) ? laa.LegalAssistantUsername__c : laa.LegalAssistantUsername__c + '.' + suffix;
                usernames.add(username);
            }
            if (String.isNotBlank(laa.LawyerUsername__c)) {
                username = String.isBlank(suffix) ? laa.LawyerUsername__c : laa.LawyerUsername__c + '.' + suffix;
                usernames.add(username);
            }
        }
        
        Map<String, User> users = new Map<String, User>();
        
        for (User u : [
            SELECT Id, Username
            FROM User
            WHERE Username IN :usernames
        ]) {
            users.put(u.Username, u);
        }
        
        for (LegalAssistantAssignment__mdt laa : LegalAssistantAssignment__mdt.getAll().values()) {
            if (
                String.isNotBlank(laa.LegalAssistantUsername__c) &&
                users.containsKey(laa.LegalAssistantUsername__c)
            ) {
                if (
                    String.isNotBlank(laa.LawyerUsername__c) &&
                    users.containsKey(laa.LawyerUsername__c)
                ) {
                    LEGAL_ASSISTANT_BY_LAWYER.put(
                        users.get(laa.LawyerUsername__c).Id,
                    users.get(laa.LegalAssistantUsername__c).Id
                        );
                } else {
                    LEGAL_ASSISTANT_BY_LAWYER.put(
                        'default',
                    users.get(laa.LegalAssistantUsername__c).Id
                        );
                }
            }
        }
    }
    
    public static void createRecords(Set<Id> serviceIds) {
        List<Services__c> services = new List<Services__c>([
            SELECT
                Id,
                Account__c,
                HonorariosIVA__c,
                Iban__c,
                Oportunidad__c,
                PaymentMethod__c,
                Payments__c,
                Precio__c,
                ScheduledDate__c,
                PricingModel__c,
                Oportunidad__r.AccountId,
                Oportunidad__r.BuyerPersona__c,
                Oportunidad__r.Contrario__c,
                Oportunidad__r.Disease__c,
                Oportunidad__r.DissabiltyCause__c,
                Oportunidad__r.DissmisalDate__c,
                //Oportunidad__r.Empresa_m_s_de_50_trabajadores__c,
                Oportunidad__r.FechaResolucionSentenciaPaternidad__c,
                Oportunidad__r.HiringDate__c,
                Oportunidad__r.Honorarios__c,
                //Oportunidad__r.LeadScoringSpainProvinces__c,
                Oportunidad__r.NumeroHijosComplementoPaternidad__c,
                Oportunidad__r.OwnerId,
                Oportunidad__r.PersonAccount__c,
                Oportunidad__r.PrestacionPaternidad__c,
                Oportunidad__r.Pretension__c,
                Oportunidad__r.Responsible__c,
                Oportunidad__r.SStype__c,
                //Oportunidad__r.StartCasePhase__c,
                //Oportunidad__r.Strategy__c,
                Oportunidad__r.Account.LastName,
                Oportunidad__r.Account.OwnerId,
                Oportunidad__r.Account.PersonContactId,
                Oportunidad__r.Account.Province__pc,
                Oportunidad__r.Owner.Alias,
                Oportunidad__r.Owner.Email,
                Oportunidad__r.RecordType.DeveloperName
            FROM Services__c
            WHERE
                Id IN :serviceIds AND
                Oportunidad__r.BuyerPersona__c != null
        ]);
        
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
        new List<Schema.SObjectType> {
            CaseRecord__c.SObjectType,
            RevisoPedido__c.SObjectType,
            Payment__c.SObjectType,
            Task.SObjectType,
            Account.SObjectType
        }
        );
        
        for (Services__c s : services ) {
            CaseRecord__c exp = new CaseRecord__c();
            
            RevisoPedido__c p = new RevisoPedido__c(
                Asesor__c           = s.Oportunidad__r.OwnerId,
            Departamento__c     = AccountService.getDepartment(s.Oportunidad__r.Account.Province__pc),
            Fecha_pedido__c     = System.today(),
            Oportunidad__c      = s.Oportunidad__r.Id,
            OwnerId             = s.Oportunidad__r.Responsible__c,
            PersonAccount__c    = s.Oportunidad__r.Account.PersonContactId,
            Precio__c           = s.Precio__c,
            SituacionPago__c    = 'Pendiente',
            Type__c             = '01',
            Abogado__c          = s.Oportunidad__r.Responsible__c
                );
            
            switch on s.Oportunidad__r.BuyerPersona__c {
                when '01', '08', '09', '10', '11' {
                    exp.CauseOfDisability__c    = s.Oportunidad__r.DissabiltyCause__c;
                    exp.Cliente__c              = s.Oportunidad__r.AccountId;
                    //exp.INSSProvince__c         = s.Oportunidad__r.LeadScoringSpainProvinces__c;
                    exp.Lawyer__c               = s.Oportunidad__r.Responsible__c;
                    exp.MainPathology__c        = s.Oportunidad__r.Disease__c;
                    exp.Opportunity__c          = s.Oportunidad__r.Id;
                    exp.Pretension__c           = s.Oportunidad__r.Pretension__c;
                    exp.SStype__c               = s.Oportunidad__r.SStype__c;
                    //exp.Strategy__c             = s.Oportunidad__r.Strategy__c;
                    exp.LegalAssistant__c       = getLegalAssistantId(exp.Lawyer__c);
                    /*
                    //smc/alo/ill
                    if (exp.Lawyer__c == '0050N000007Jgb2QAC' || exp.Lawyer__c == '0057S0000011ihLQAQ' || exp.Lawyer__c == '0057S0000011tjmQAA') {
                        //julia
                        exp.LegalAssistant__c       = '0057S000002XmgQQAS';
                    } else {
                        //luis
                        exp.LegalAssistant__c       = '0057S000002XmgaQAC';
                    }
                     */
                    exp.SSDisabilityPhases__c   = getDisabilityPhase(s.Oportunidad__r);
                    exp.RecordTypeId            = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName().get('SSDisability').getRecordTypeId();
                    p.Name                      = 'Pedido ';
                    
                    if (s.Oportunidad__r.BuyerPersona__c == '10') {
                        p.Name                  += 'Discapacidad ';
                        p.Clase_Servicio__c     = 'Discapacidad';
                    } else {
                        p.Name                  += 'IP ';
                        p.Clase_Servicio__c     = 'IP';
                    }
                    
                    p.Name += + System.now().format('yyyy-MM-dd') + ' ' + s.Oportunidad__r.Account.LastName;
                }
                when '04', '03' {
                    exp.CauseOfDisability__c    = s.Oportunidad__r.DissabiltyCause__c;
                    exp.Cliente__c              = s.Oportunidad__r.AccountId;
                    //exp.INSSProvince__c         = s.Oportunidad__r.LeadScoringSpainProvinces__c;
                    exp.Lawyer__c               = s.Oportunidad__r.Responsible__c;
                    exp.LegalAssistant__c       = getLegalAssistantId(exp.Lawyer__c);
                    /*
                    //smc/alo/ill
                    if (exp.Lawyer__c == '0050N000007Jgb2QAC' || exp.Lawyer__c == '0057S0000011ihLQAQ' || exp.Lawyer__c == '0057S0000011tjmQAA') {
                        //julia
                        exp.LegalAssistant__c       = '0057S000002XmgQQAS';
                    } else {
                        //luis
                        exp.LegalAssistant__c       = '0057S000002XmgaQAC';
                    }
                     */
                    exp.MainPathology__c        = s.Oportunidad__r.Disease__c;
                    exp.Opportunity__c          = s.Oportunidad__r.Id;
                    exp.Pretension__c           = s.Oportunidad__r.Pretension__c;
                    exp.RecordTypeId            = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName().get('DisabilityRevision').getRecordTypeId();
                    exp.SSDisabilityPhases__c   = getDisabilityPhase(s.Oportunidad__r);
                    exp.SStype__c               = s.Oportunidad__r.SStype__c;
                    //exp.Strategy__c             = s.Oportunidad__r.Strategy__c;
                    p.Name                      = 'Pedido IP ' + System.now().format('yyyy-MM-dd') + ' ' + s.Oportunidad__r.Account.LastName;
                    p.Clase_Servicio__c         = 'IP';
                }
                when '02' {
                    exp.CauseOfDisability__c        = s.Oportunidad__r.DissabiltyCause__c;
                    exp.Cliente__c                  = s.Oportunidad__r.AccountId;
                    //exp.INSSProvince__c             = s.Oportunidad__r.LeadScoringSpainProvinces__c;
                    exp.Lawyer__c                   = s.Oportunidad__r.Responsible__c;
                    exp.LegalAssistant__c           = getLegalAssistantId(exp.Lawyer__c);
                    /*
                    //smc/alo/ill
                    if (exp.Lawyer__c == '0050N000007Jgb2QAC' || exp.Lawyer__c == '0057S0000011ihLQAQ' || exp.Lawyer__c == '0057S0000011tjmQAA') {
                        //julia
                        exp.LegalAssistant__c       = '0057S000002XmgQQAS';
                    } else {
                        //luis
                        exp.LegalAssistant__c       = '0057S000002XmgaQAC';
                    }
                     */
                    exp.MainPathology__c            = s.Oportunidad__r.Disease__c;
                    exp.Opportunity__c              = s.Oportunidad__r.Id;
                    exp.Pretension__c               = s.Oportunidad__r.Pretension__c;
                    exp.RecordTypeId                = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName().get('SSMedicalDischarge').getRecordTypeId();
                    exp.SSMedicalDischargePhases__c = 'Estudio';
                    exp.SStype__c                   = s.Oportunidad__r.SStype__c;
                    //exp.Strategy__c                 = s.Oportunidad__r.Strategy__c;
                    p.Name                          = 'Pedido IT ' + System.now().format('yyyy-MM-dd') + ' ' + s.Oportunidad__r.Account.LastName;
                    p.Clase_Servicio__c             = 'IT';
                }
                when '05' {
                    exp.Cliente__c                          = s.Oportunidad__r.AccountId;
                    exp.ContractDate__c                     = s.Oportunidad__r.HiringDate__c;
                    exp.DismissalDate__c                    = s.Oportunidad__r.DissmisalDate__c;
                    //exp.Empresa_m_s_de_50_trabajadores__c   = s.Oportunidad__r.Empresa_m_s_de_50_trabajadores__c;
                    //exp.INSSProvince__c                     = s.Oportunidad__r.LeadScoringSpainProvinces__c;
                    exp.Lawyer__c                           = s.Oportunidad__r.Responsible__c;
                    exp.LegalAssistant__c                   = getLegalAssistantId(exp.Lawyer__c);
                    /*
                    //smc/alo/ill
                    if (exp.Lawyer__c == '0050N000007Jgb2QAC' || exp.Lawyer__c == '0057S0000011ihLQAQ' || exp.Lawyer__c == '0057S0000011tjmQAA') {
                        //julia
                        exp.LegalAssistant__c       = '0057S000002XmgQQAS';
                    } else {
                        //luis
                        exp.LegalAssistant__c       = '0057S000002XmgaQAC';
                    }
                     */
                    exp.Opportunity__c                      = s.Oportunidad__r.Id;
                    exp.Pretension__c                       = s.Oportunidad__r.Pretension__c;
                    exp.RecordTypeId                        = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName().get('LaborDismissal').getRecordTypeId();
                    //exp.Strategy__c                         = s.Oportunidad__r.Strategy__c;
                    p.Name                                  = 'Pedido Despido ' + System.now().format('yyyy-MM-dd') + ' ' + s.Oportunidad__r.Account.LastName;
                    p.Clase_Servicio__c                     = 'Despido';
                }
                when '06' {
                    exp.CivilOrdinaryPhases__c  = 'Estudio';
                    exp.Cliente__c              = s.Oportunidad__r.AccountId;
                    exp.CompanyOpposite__c      = s.Oportunidad__r.Contrario__c;
                    //exp.INSSProvince__c         = s.Oportunidad__r.LeadScoringSpainProvinces__c;
                    exp.Lawyer__c               = s.Oportunidad__r.Responsible__c;
                    exp.LegalAssistant__c       = getLegalAssistantId(exp.Lawyer__c);
                    /*
                    //smc/alo/ill
                    if (exp.Lawyer__c == '0050N000007Jgb2QAC' || exp.Lawyer__c == '0057S0000011ihLQAQ' || exp.Lawyer__c == '0057S0000011tjmQAA') {
                        //julia
                        exp.LegalAssistant__c       = '0057S000002XmgQQAS';
                    } else {
                        //luis
                        exp.LegalAssistant__c       = '0057S000002XmgaQAC';
                    }
                     */
                    exp.Opportunity__c          = s.Oportunidad__r.Id;
                    exp.Pretension__c           = s.Oportunidad__r.Pretension__c;
                    exp.RecordTypeId            = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName().get('CivilOrdinary').getRecordTypeId();
                    //exp.Strategy__c             = s.Oportunidad__r.Strategy__c;
                    p.Name                      = 'Pedido SV ' + System.now().format('yyyy-MM-dd') + ' ' + s.Oportunidad__r.Account.LastName;
                    p.Clase_Servicio__c         = 'Seguro de vida';
                }
                when '16' {
                    exp.Cliente__c                              = s.Oportunidad__r.AccountId;
                    exp.FechaReconocimientoPrestacion__c      = s.Oportunidad__r.FechaResolucionSentenciaPaternidad__c;
                    //exp.INSSProvince__c                         = s.Oportunidad__r.LeadScoringSpainProvinces__c;
                    exp.Lawyer__c                               = s.Oportunidad__r.Responsible__c;
                    exp.LegalAssistant__c                       = getLegalAssistantId(exp.Lawyer__c);
                    /*
                    //smc/alo/ill
                    if (exp.Lawyer__c == '0050N000007Jgb2QAC' || exp.Lawyer__c == '0057S0000011ihLQAQ' || exp.Lawyer__c == '0057S0000011tjmQAA') {
                        //julia
                        exp.LegalAssistant__c       = '0057S000002XmgQQAS';
                    } else {
                        //luis
                        exp.LegalAssistant__c       = '0057S000002XmgaQAC';
                    }
                     */
                    exp.NumeroHijosComplementoPaternidad__c     = s.Oportunidad__r.NumeroHijosComplementoPaternidad__c;
                    exp.Opportunity__c                          = s.Oportunidad__r.Id;
                    exp.PrestacionPaternidad__c                 = s.Oportunidad__r.PrestacionPaternidad__c;
                    exp.Pretension__c                           = s.Oportunidad__r.Pretension__c;
                    exp.RecordTypeId                            = Schema.SObjectType.CaseRecord__c.getRecordTypeInfosByDeveloperName().get('SSDisability').getRecordTypeId();
                    exp.SSDisabilityPhases__c                   = 'Estudio';
                    //exp.Strategy__c                           = s.Oportunidad__r.Strategy__c;
                    p.Name                                      = 'Pedido Complemento Paternidad ' + System.now().format('yyyy-MM-dd') + ' ' + s.Oportunidad__r.Account.LastName;
                    p.Clase_Servicio__c                         = 'Complemento paternidad';
                }
                when else {
                    continue;
                }
            }
            
            if (
                s.Payments__c > 0 &&
                s.HonorariosIVA__c != null &&
                s.ScheduledDate__c != null &&
                s.PricingModel__c != 'Porcentaje a Resultado'
            ) {
                for (Integer i = 0; i < s.Payments__c; i++) {
                    String status = s.PaymentMethod__c == '01' || (s.PaymentMethod__c == '02' && String.isNotBlank(s.Iban__c)) ?
                        '02' : '01';
                    
                    uow.registerNew(
                        new Payment__c(
                        Service__c          = s.Id,
                    PaymentAmount__c    = s.HonorariosIVA__c / s.Payments__c,
                    ScheduledDate__c    = s.ScheduledDate__c.addMonths(i),
                    Account__c          = s.Account__c,
                    PaymentMethod__c    = s.PaymentMethod__c,
                    Status__c           = status,
                    Lawyer__c           = s.Oportunidad__r.OwnerId
                        ),
                    Payment__c.Pedido__c,
                    p
                        );
                }
            }
            
            if (String.isNotEmpty(s.Oportunidad__r.AccountId)) {
                uow.registerDirty(
                    new Account(
                    Id = s.Oportunidad__r.AccountId,
                //LeadStatus__pc = '[Customer] - Cliente - Caso en Proceso',
                LifecycleStageHubspot__pc = 'customer'
                    )
                    );
            }
            
            uow.registerNew(exp);
            uow.registerNew(p, RevisoPedido__c.Expediente__c, exp);
            
            uow.commitWork();
        }
    }
    
    public static void setName(List<Services__c> services) {
        Set<Id> opportunityIds = new Set<Id>();
        
        for (Services__c s : services) {
            if (String.isNotEmpty(s.Oportunidad__c)) {
                opportunityIds.add(s.Oportunidad__c);
            }
        }
        
        Map<Id, Opportunity> opportunities = new Map<Id, Opportunity>([
            SELECT Id, Account.LastName
            FROM Opportunity
            WHERE Id IN :opportunityIds
        ]);
        
        for (Services__c s : services) {
            s.Name =
                s.Service_Type__c + ' ' +
                opportunities?.get(s.Oportunidad__c)?.Account.LastName + ' ' +
                System.now().format('yyyy-MM-dd');
        }
    }
    
    public static void setFee(List<Services__c> services) {
        Map<String, InitialAssessmentFee__mdt> fees = new Map<String, InitialAssessmentFee__mdt>();
        Map<String, InitialAssessmentDiscount__mdt> discounts = new Map<String, InitialAssessmentDiscount__mdt>();
        
        for (InitialAssessmentFee__mdt md : InitialAssessmentFee__mdt.getAll().values()) {
            fees.put(md.MasterLabel, md);
        }
        
        for (InitialAssessmentDiscount__mdt md : InitialAssessmentDiscount__mdt.getAll().values()) {
            discounts.put(md.MasterLabel, md);
        }
        
        for (Services__c s : services) {
            
            if (s.PricingModel__c == 'Porcentaje a Resultado') {
                s.Tarifa__c = 0;
                s.Precio__c = 0;
                continue;
            }
            
            Decimal fee = 0;
            Decimal discount = 0;
            
            if (fees.containsKey(s.Service_Type__c)) {
                fee = fees.get(s.Service_Type__c).Fee__c;
            }
            
            if (discounts.containsKey(s.Descuento__c)) {
                discount = discounts.get(s.Descuento__c).Discount__c;
            }
            
            s.Tarifa__c = fee;
            s.Precio__c = fee - discount / 100 * fee;
        }
    }
    
    public static void setTemplateText(List<Services__c> services) {
        Set<Id> opportunityIds = new Set<Id>();
        Set<Id> contrarioIds = new Set<Id>();
        
        for (Services__c s : services) {
            if (String.isNotEmpty(s.Oportunidad__c)) {
                opportunityIds.add(s.Oportunidad__c);
            }
            if (String.isNotEmpty(s.Contrario__c)) {
                contrarioIds.add(s.Contrario__c);
            }
        }
        
        Map<Id, Opportunity> opportunities = new Map<Id, Opportunity>([
            SELECT Id, BuyerPersona__c, RecordType.DeveloperName, DissmisalDate__c, Contrario__r.Name, policy_number__c
            FROM Opportunity
            WHERE Id IN :opportunityIds
        ]);
        
        Map<Id, Contrario__c> contrarios = new Map<Id, Contrario__c>([
            SELECT Id, Name
            FROM Contrario__c
            WHERE Id IN :contrarioIds
        ]);
        
        String honorariosFinalesIp = System.Label.HonorariosFinalesIpA + '\n\n' + System.Label.HonorariosFinalesIpB;
        
        for (Services__c s : services) {
            switch on opportunities.get(s.Oportunidad__c)?.BuyerPersona__c {
                //Antonio, Carolina y Mauricio
                when '01', '11', '08' {
                    s.DateContract__c           = System.today();
                    s.Honorarios_finales__c     = honorariosFinalesIp;
                    s.Honorarios_iniciales__c   = System.Label.HonorariosInicialesIp;
                    s.Objeto_del_contrato__c    = System.Label.ObjetoContratoIp;
                }
                //Manuel
                when '04' {
                    s.DateContract__c           = System.today();
                    s.Honorarios_finales__c     = honorariosFinalesIp;
                    s.Honorarios_iniciales__c   = System.Label.HonorariosInicialesIp;
                    s.Objeto_del_contrato__c    = System.Label.ObjetoContratoManuel;
                }
                //Montse
                when '09' {
                    s.DateContract__c           = System.today();
                    s.Honorarios_finales__c     = honorariosFinalesIp;
                    s.Honorarios_iniciales__c   = System.Label.HonorariosInicialesIp;
                    s.Objeto_del_contrato__c    = System.Label.ObjetoContratoMontse;
                }
                //Pablo
                when '03' {
                    s.DateContract__c           = System.today();
                    s.Honorarios_finales__c     = honorariosFinalesIp;
                    s.Honorarios_iniciales__c   = System.Label.HonorariosInicialesIp;
                    s.Objeto_del_contrato__c    = System.Label.ObjetoContratoPablo;
                }
                //Encarna
                when '02' {
                    s.DateContract__c           = System.today();
                    s.Honorarios_finales__c     = System.Label.HonorariosFinalesEncarna;
                    s.Honorarios_iniciales__c   = System.Label.HonorariosInicialesIp;
                    s.Objeto_del_contrato__c    = System.Label.ObjetoContratoEncarna;
                }
                //Esther
                when '10' {
                    s.DateContract__c           = System.today();
                    s.Honorarios_finales__c     = System.Label.HonorariosFinalesEsther;
                    s.Honorarios_iniciales__c   = System.Label.HonorariosInicialesIp;
                    s.Objeto_del_contrato__c    = System.Label.ObjetoContratoEsther;
                }
                //Marta
                when '05' {
                    s.DateContract__c = System.today();
                    s.Objeto_del_contrato__c = System.Label.ObjetoContratoMarta;
                    
                    if (s.PricingModel__c == 'Porcentaje a Resultado') {
                        s.Honorarios_iniciales__c = System.Label.HonorariosInicialesMarta_Resultado;
                        s.Honorarios_finales__c   = System.Label.HonorariosFinalesMarta_Resultado;
                    } else {
                        s.Honorarios_iniciales__c = System.Label.HonorariosInicialesMarta;
                        s.Honorarios_finales__c   = System.Label.HonorariosFinalesMarta;
                    }
                }
                //Miguel
                when '06' {
                    s.DateContract__c           = System.today();
                    s.Honorarios_finales__c     = System.Label.HonorariosFinalesMiguel;
                    s.Honorarios_iniciales__c   = System.Label.HonorariosInicialesMiguel;
                    s.Objeto_del_contrato__c    = System.Label.ObjetoContratoMiguel;
                }
                //Alfredo
                when '16' {
                    s.DateContract__c           = System.today();
                    s.Honorarios_finales__c     = System.Label.HonorariosFinalesAlfredo;
                    s.Honorarios_iniciales__c   = System.Label.HonorariosInicialesAlfredo;
                    s.Objeto_del_contrato__c    = System.Label.ObjetoContratoAlfredo;
                }
            }

            if (String.isNotBlank(s.Honorarios_finales__c) && s.Honorarios_finales__c.contains('{SuccessPercentage}')) {
                String formattedPercentage = formatSuccessPercentage(s.SuccessPercentage__c);
                s.Honorarios_finales__c = s.Honorarios_finales__c.replaceAll('\\{SuccessPercentage\\}', formattedPercentage);
            }
            
            if (String.isNotBlank(s.Honorarios_iniciales__c)) {
                s.Honorarios_iniciales__c = s.Honorarios_iniciales__c.replaceAll('\\{Precio\\}', s.Precio__c.format());
                s.Honorarios_iniciales__c = s.Honorarios_iniciales__c.replaceAll('\\{PrecioX2\\}', (s.Precio__c * 2).format());
            }
            
            if (String.isNotBlank(s.Objeto_del_contrato__c)) {
                if (opportunities.get(s.Oportunidad__c)?.DissmisalDate__c != null) {
                    Date dissmisalDate = opportunities.get(s.Oportunidad__c).DissmisalDate__c;
                    Datetime dissmisalDatetime = Datetime.newInstance(dissmisalDate.year(), dissmisalDate.month(), dissmisalDate.day());
                    
                    s.Objeto_del_contrato__c = s.Objeto_del_contrato__c.replaceAll(
                        '\\{DissmisalDate\\}',
                    dissmisalDatetime.format('dd/MM/YYYY')
                        );
                }
                
                if (opportunities.get(s.Oportunidad__c)?.Contrario__r?.Name != null) {
                    s.Objeto_del_contrato__c = s.Objeto_del_contrato__c.replaceAll(
                        '\\{ContrarioName\\}',
                    opportunities.get(s.Oportunidad__c)?.Contrario__r?.Name
                        );
                }
                
                if (opportunities.get(s.Oportunidad__c)?.policy_number__c != null) {
                    s.Objeto_del_contrato__c = s.Objeto_del_contrato__c.replaceAll(
                        '\\{PolicyNumber\\}',
                    opportunities.get(s.Oportunidad__c)?.policy_number__c
                        );
                }
                
                if (contrarios.get(s.Contrario__c)?.Name != null) {
                    s.Objeto_del_contrato__c = s.Objeto_del_contrato__c.replaceAll(
                        '\\{ServicioContrarioName\\}',
                    contrarios.get(s.Contrario__c)?.Name
                        );
                }
            }
        }
    }
    
    private static String formatSuccessPercentage(Decimal successPercentage) {
        if (successPercentage == null) {
            return '';
        }
        
        Decimal percentage = successPercentage * 100;
        return percentage.stripTrailingZeros().toPlainString() + '%';
    }
    
    public static void setPaymentPlanText(List<Services__c> services) {
        for (Services__c s : services) {
            if (s.ScheduledDate__c == null || s.Payments__c == null || s.Precio__c == null) {
                continue;
            }
            
            s.PaymentMethodText__c = '';
            
            for (Integer i = 0; i < s.Payments__c; i++) {
                switch on i + 1 {
                    when 1 {
                        s.PaymentMethodText__c += '1er ';
                    }
                    when 2 {
                        s.PaymentMethodText__c += '2do ';
                    }
                    when 3 {
                        s.PaymentMethodText__c += '3er ';
                    }
                }
                
                s.PaymentMethodText__c += 'pago de ' + (s.Precio__c * 1.21 / s.Payments__c).format() + ' € el ';
                
                Datetime scheduledDatetime = Datetime.newInstance(s.ScheduledDate__c.addMonths(i).year(), s.ScheduledDate__c.addMonths(i).month(), s.ScheduledDate__c.addMonths(i).day());
                s.PaymentMethodText__c += scheduledDatetime.format('d') + ' de ' + getMonth(scheduledDatetime) + ' de ' + scheduledDatetime.format('yyyy') + '\n';
            }
            
            s.PaymentMethodText__c = s.PaymentMethodText__c.trim();
        }
    }
    
    private static String getMonth(Datetime dt) {
        
        if (dt == null) {
            return null;
        }
        
        switch on dt.month() {
            when 1 {
                return 'enero';
            }
            when 2 {
                return 'febrero';
            }
            when 3 {
                return 'marzo';
            }
            when 4 {
                return 'abril';
            }
            when 5 {
                return 'mayo';
            }
            when 6 {
                return 'junio';
            }
            when 7 {
                return 'julio';
            }
            when 8 {
                return 'agosto';
            }
            when 9 {
                return 'septiembre';
            }
            when 10 {
                return 'octubre';
            }
            when 11 {
                return 'noviembre';
            }
            when 12 {
                return 'diciembre';
            }
        }
        
        return null;
    }
    
    private static String getOwner(Opportunity o) {
        String owner = null;
        
        switch on o.Owner.Alias {
            when 'JCR' {
                owner = '0050N0000089fukQAA';
            }
            when 'APM' {
                owner = '0050N0000089fukQAA';
            }
            when 'MNH' {
                owner = '0050N0000089fukQAA';
            }
            when 'JCV' {
                owner = '0050N0000089fukQAA';
            }
            when 'SMC' {
                owner = '0050N0000089fukQAA';
            }
            when 'ALO' {
                owner = '0053V000000hXQ4QAM';
            }
            when 'ILL' {
                owner = '0053V000000hXQ4QAM';
            }
            when else {
                owner = '0050N0000089fukQAA';
            }
        }
        
        return owner;
    }
    
    private static String getDisabilityPhase(Opportunity o) {
        String phase = null;
        
        /*
        switch on o.StartCasePhase__c {
            when 'Presentar solicitud' {
                phase = 'Presentación solicitud';
            }
            when 'Resolución INSS' {
                phase = 'Resolución';
            }
            when 'Presentación demanda' {
                phase = 'Presentación demanda';
            }
            when 'Juicio pendiente' {
                phase = 'Admisión';
            }
            when 'Sentencia' {
                phase = 'Sentencia';
            }
            when else {
                phase = 'Estudio';
            }
        }
         */
        
        return phase;
    }
    
    private static Id getLegalAssistantId(Id lawyerId) {
        return LEGAL_ASSISTANT_BY_LAWYER.containsKey(lawyerId) ?
            LEGAL_ASSISTANT_BY_LAWYER.get(lawyerId) :
            LEGAL_ASSISTANT_BY_LAWYER.get('default');
    }
    
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getDiscounts() {
        Map<String, String> result = new Map<String, String>();
        for (Schema.PicklistEntry e : Services__c.Descuento__c.getDescribe().getPickListValues()) {
            result.put(e.getValue(), e.getLabel());
        }
        return result;
    }
}