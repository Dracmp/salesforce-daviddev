public without sharing class OpportunityWizardService {
    @AuraEnabled
    public static void sendPaymentMail(Id opportunityId) {
        if (String.isBlank(opportunityId)) {
            return;
        }

        List<EmailTemplate> templates = new List<EmailTemplate>([
            SELECT Id FROM EmailTemplate WHERE DeveloperName = 'PremiumPayment'
        ]);

        if (templates.isEmpty()) {
            return;
        }

        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT Id, Account.PersonContactId FROM Opportunity WHERE Id = :opportunityId
        ]);

        if (opportunities.isEmpty()) {
            return;
        }

        Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
        msg.setWhatId(opportunities[0].Id);
        msg.setTargetObjectId(opportunities[0].Account.PersonContactId);
        msg.setTemplateId(templates[0].Id);

        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{msg});
    }

    @AuraEnabled
    public static void sendBookingMail(Id opportunityId) {
        if (String.isBlank(opportunityId)) {
            return;
        }

        List<EmailTemplate> templates = new List<EmailTemplate>([
            SELECT Id FROM EmailTemplate WHERE DeveloperName = 'CalendlyBooking'
        ]);

        if (templates.isEmpty()) {
            return;
        }

        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT Id, Account.PersonContactId FROM Opportunity WHERE Id = :opportunityId
        ]);

        if (opportunities.isEmpty()) {
            return;
        }

        Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
        msg.setWhatId(opportunities[0].Id);
        msg.setTargetObjectId(opportunities[0].Account.PersonContactId);
        msg.setTemplateId(templates[0].Id);

        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{msg});
    }

    @AuraEnabled
    public static String getCalendlyUrl(Id opportunityId) {
        if (String.isBlank(opportunityId)) {
            return null;
        }

        List<Opportunity> opportunities = new List<Opportunity>([
            SELECT
                Id,
                InPersonBooking__c,
                Account.FirstName,
                Account.LastName,
                Account.PersonEmail,
                Account.Phone,
                Account.PremiumId__pr.PrivateConsultationURL__c,
                Account.Province__pc,
                (
                    SELECT Id, Name, Product2.Name, PricebookEntry.Pricebook2.Name
                    FROM OpportunityLineItems
                )
            FROM Opportunity WHERE Id = :opportunityId
        ]);

        if (opportunities.isEmpty() || opportunities[0].OpportunityLineItems.isEmpty()) {
            return null;
        }

        String servicio = null;

        switch on opportunities[0].OpportunityLineItems[0].Product2.Name {
            when 'Revisión de oficio' {
                servicio = 'servicios-online/revision-oficio';
            }
            when 'Compatibilidad trabajo' {
                servicio = 'servicios-online/compatibilidad-incapacidad-con-trabajo';
            }
            when 'Jubilación - Cálculo' {
                if (opportunities[0].InPersonBooking__c) {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'servicio-jubilacion/estudio-y-calculo-de-jubilacion-ecbcn';
                        }
                        when '28' {
                            servicio = 'servicio-jubilacion/estudio-y-calculo-de-jubilacion-ecmad';
                        }
                        when else {
                            return null;
                        }
                    }
                } else {
                    servicio = 'servicio-jubilacion/calculo-de-jubilacion';
                }
            }
            when 'Jubilación - Presentación' {
                if (opportunities[0].InPersonBooking__c) {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'servicio-jubilacion/estudio-y-calculo-de-jubilacion-ecbcn';
                        }
                        when '28' {
                            servicio = 'servicio-jubilacion/estudio-calculo-y-presentacion-de-jubilacion-ecpmad';
                        }
                        when else {
                            return null;
                        }
                    }
                } else {
                    servicio = 'servicio-jubilacion/estudio-calculo-presentacion-jubilacion';
                }
            }
            when 'CP' {
                if (opportunities[0].InPersonBooking__c) {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'servicios-online/consultoria-privada-bcn';
                        }
                        when '28' {
                            servicio = 'servicios-online/consultoria-privada-mad';
                        }
                        when else {
                            return null;
                        }
                    }
                } else if (opportunities[0].OpportunityLineItems[0].PricebookEntry.Pricebook2.Name.contains('Premium')) {
                    if (String.isNotBlank(opportunities[0].Account.PremiumId__pr.PrivateConsultationURL__c)) {
                        servicio = opportunities[0].Account.PremiumId__pr.PrivateConsultationURL__c;
                    } else {
                        return null;
                    }
                } else {
                    servicio = 'servicios-online/consultoria-privada';
                }
            }
            when 'CP Jorge' {
                servicio = 'jcvca/consultoria-privada';
            }
            when 'Despido' {
                if (opportunities[0].InPersonBooking__c) {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'abogados-campmany/visita-despido-campmany-presencial-bcn';
                        }
                        when '28' {
                            servicio = 'abogados-campmany/visita-despido-campmany-presencial-mad';
                        }
                        when else {
                            return null;
                        }
                    }
                } else {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'abogados-campmany/visita-despido-campmany-telematica-bcn';
                        }
                        when '28' {
                            servicio = 'abogados-campmany/visita-despido-campmany-telematica-mad';
                        }
                        when else {
                            servicio = 'abogados-campmany/visita-despido-telematica';
                        }
                    }
                }
            }
            when 'Discapacidad' {
                if (opportunities[0].InPersonBooking__c) {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'abogados-campmany/visita-discapacidad-campmany-presencial-oficina-bcn';
                        }
                        when '28' {
                            servicio = 'abogados-campmany/visita-discapacidad-campmany-presencial-madrid';
                        }
                        when else {
                            return null;
                        }
                    }
                } else {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'abogados-campmany/visita-discapacidad-campmany-telematica-bcn';
                        }
                        when '28' {
                            servicio = 'abogados-campmany/visita-discapacidad-campmany-telematica-mad';
                        }
                        when else {
                            servicio = 'abogados-campmany/visita-discapacidad-campmany-telematica';
                        }
                    }
                }
            }
            when 'Impugnación alta' {
                if (opportunities[0].InPersonBooking__c) {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'abogados-campmany/visita-alta-campmany-presencial-oficin';
                        }
                        when '28' {
                            servicio = 'abogados-campmany/visita-alta-campmany-presencial-madrid';
                        }
                        when else {
                            return null;
                        }
                    }
                } else {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'abogados-campmany/visita-alta-campmany-telematica-bcn';
                        }
                        when '28' {
                            servicio = 'abogados-campmany/visita-alta-campmany-telematica-mad';
                        }
                        when else {
                            servicio = 'abogados-campmany/visita-alta-campmany-telematica';
                        }
                    }
                }
            }
            when 'Seguro de vida' {
                if (opportunities[0].InPersonBooking__c) {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'abogados-campmany/visita-seguro-laboral-campmany-presencial-bcn';
                        }
                        when '28' {
                            servicio = 'abogados-campmany/visita-seguro-campmany-presencial-madrid';
                        }
                        when else {
                            return null;
                        }
                    }
                } else {
                    switch on opportunities[0].Account.Province__pc {
                        when '08' {
                            servicio = 'abogados-campmany/visita-seguro-campmany-telematica-bcn';
                        }
                        when '28' {
                            servicio = 'abogados-campmany/visita-seguro-campmany-telematica-mad';
                        }
                        when else {
                            servicio = 'abogados-campmany/visita-seguro-campmany-telematica';
                        }
                    }
                }
            }
            when else {
                
            }
        }

        if (String.isBlank(servicio)) {
            return null;
        }

        String url = 'https://calendly.com/' + servicio + '?month=' + System.now().format('YYYY-MM');

        if (String.isNotBlank(opportunities[0].Account.FirstName)) {
            url += '&first_name=' + opportunities[0].Account.FirstName;
        }

        if (String.isNotBlank(opportunities[0].Account.LastName)) {
            url += '&last_name=' + opportunities[0].Account.LastName;
        }

        if (String.isNotBlank(opportunities[0].Account.PersonEmail)) {
            url += '&email=' + opportunities[0].Account.PersonEmail;
        }

        if (String.isNotBlank(opportunities[0].Account.Phone)) {
            url += '&a1=' + opportunities[0].Account.Phone;
        }

        return url;
    }

    @AuraEnabled
    public static Integer monthsUntilToday(Date startDate) {
        return DateService.monthsBetween(startDate, System.today());
    }

    @AuraEnabled
    public static String base64EncodeString(String input) {
        if (String.isBlank(input)) {
            return null;
        }

        return EncodingUtil.base64Encode(Blob.valueOf(input));
    }

    @AuraEnabled
    public static Id upsertTask(Task t) {
        upsert t;
        return t.Id;
    }

    @AuraEnabled
    public static Id getG1Owner(Opportunity o) {
        OpportunityService.roundRobinG1(new List<Opportunity>{o});
        return String.isBlank(o.OwnerId) ? UserInfo.getUserId() : o.OwnerId;
    }
}