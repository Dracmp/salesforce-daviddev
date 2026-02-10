public without sharing class OpportunityService {
    private static final String OTHER = 'Other';

    public static Boolean isOpportunity(Id parentId) {
        return getObjectNameFromId(parentId).equalsIgnoreCase(Quip.OPPORTUNITY_TYPE);
    }

    public static String getObjectNameFromId(Id recordId) {
        return recordId.getSObjectType().getDescribe().getName();
    }

    public static String getDisplayName(String field, String documentName, String userProvidedName) {
        String displayName;
        if (!field.equalsIgnoreCase(OTHER)) {
            displayName = Opportunity.SObjectType.getDescribe().fields.getMap().get(field).getDescribe().getLabel();
        } else {
            displayName = String.isBlank(userProvidedName) ? documentName : userProvidedName;
        }
        return displayName;
    }

    public static void updateRecord(Id parentId, String field) {
        System.debug(parentId + ' ' + field);
        Opportunity record = (Opportunity) SObjectRepository.getRecordAllFields(
            parentId,
            getObjectNameFromId(parentId)
        );
        Boolean checkbox = (Boolean) record.get(field);
        if (!checkbox) {
            record.put(field, true);
            update record;
        }
    }

    public static void updateOpportunityCheckbox(Id documentId, String name, Id recordId) {
        Opportunity record;
        try {
            record = (Opportunity) SObjectRepository.getRecordAllFields(recordId, getObjectNameFromId(recordId));
        } catch (Exception e) {
        }
        if (record.Id != null && !name.equalsIgnoreCase(OTHER)) {
            record.put(name, false);
            update record;
        }
    }

    public static void sendContractEmail(Set<Id> opportunityIds) {
        List<Opportunity> opportunities = new List<Opportunity>(
            [
                SELECT Id, AccountId, OwnerId, Account.PersonContactId, Owner.Email
                FROM Opportunity
                WHERE Id IN :opportunityIds AND AccountId != NULL
            ]
        );

        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        List<EmailTemplate> templates = new List<EmailTemplate>(
            [
                SELECT Id
                FROM EmailTemplate
                WHERE DeveloperName = 'Contrato_alerta'
            ]
        );

        if (templates.isEmpty()) {
            System.debug(LoggingLevel.ERROR, 'Email Template Not Found');
            return;
        }

        for (Opportunity o : opportunities) {
            Messaging.SingleEmailMessage msg = Messaging.renderStoredEmailTemplate(
                templates.get(0).Id,
                o.OwnerId,
                o.AccountId
            );

            msg.setSaveAsActivity(false);
            msg.setTargetObjectId(o.OwnerId);
            emails.add(msg);
        }

        List<Messaging.SendEmailResult> sendResults = Messaging.sendEmail(emails);
        System.debug(LoggingLevel.INFO, sendResults);
    }

    public static void setAsClosedWon(List<Opportunity> opportunities) {
        for (Opportunity o : opportunities) {
            o.StageName = 'Closed Won';
        }
    }

    public static void roundRobin(List<Opportunity> opportunities) {
        String suffix = PremiumLawyerRoundRobinService.domainInfo.getSandboxName();
        Set<String> usernames = new Set<String>();

        for (OpportunityRoundRobin__mdt rr : OpportunityRoundRobin__mdt.getAll().values()) {
            String username = String.isBlank(suffix) ? rr.Username__c : rr.Username__c + '.' + suffix;

            if (rr.IsActive__c) {
                usernames.add(username);
            }
        }

        Map<Id, OpportunityOwner> opportunitiesByOwnerId = new Map<Id, OpportunityOwner>();

        for (User u : [
            SELECT Id
            FROM User
            WHERE Username IN :usernames AND IsActive = TRUE
        ]) {
            OpportunityOwner oo = new OpportunityOwner();
            oo.ownerId = u.Id;
            oo.recordCount = 0;

            opportunitiesByOwnerId.put(u.Id, oo);
        }

        for (AggregateResult ar : [
            SELECT COUNT(Id), OwnerId
            FROM Opportunity
            WHERE OwnerId IN :opportunitiesByOwnerId.keySet() AND CreatedDate = THIS_WEEK
            GROUP BY OwnerId
        ]) {
            opportunitiesByOwnerId.get((Id) ar.get('OwnerId')).recordCount = (Integer) ar.get('expr0');
        }

        List<OpportunityOwner> owners = new List<OpportunityOwner>(opportunitiesByOwnerId.values());

        owners.sort();

        for (Opportunity o : opportunities) {
            if (!owners.isEmpty()) {
                o.OwnerId = owners[0].ownerId;
                owners[0].recordCount++;
                owners.sort();
            }
        }
    }

    public static void roundRobinG1(List<Opportunity> opportunities) {
        String suffix = PremiumLawyerRoundRobinService.domainInfo.getSandboxName();
        Set<String> usernames = new Set<String>();

        Set<Id> accountIds = new Set<Id>();

        for (Opportunity o : opportunities) {
            if (String.isNotBlank(o.AccountId)) {
                accountIds.add(o.AccountId);
            }
        }

        Map<Id, Account> accounts = new Map<Id, Account>([
            SELECT Id, Province__pc
            FROM Account
            WHERE Id IN :accountIds AND Province__pc != null
        ]);

        Map<String, ProvinceAssignment__mdt> provinces = new Map<String, ProvinceAssignment__mdt>();

        for(ProvinceAssignment__mdt pa : ProvinceAssignment__mdt.getAll().values()) {
            provinces.put(pa.ProvinceCode__c, pa);
        }

        Map<String, OpportunityOwner> opportunitiesByUsername = new Map<String, OpportunityOwner>();
        Map<String, Map<String, OpportunityOwner>> groupsWithOwners = new Map<String, Map<String, OpportunityOwner>>();

        for (OwnershipGroup__mdt og : OwnershipGroup__mdt.getAll().values()) {
            String username = String.isBlank(suffix) ? og.Username__c : og.Username__c + '.' + suffix;

            if (og.IsActive__c) {
                usernames.add(username);
            }
        }

        for (User u : [
            SELECT Id, Username
            FROM User
            WHERE Username IN :usernames AND IsActive = TRUE
        ]) {
            OpportunityOwner oo = new OpportunityOwner();
            oo.ownerId = u.Id;
            oo.recordCount = 0;

            opportunitiesByUsername.put(u.Username.toLowerCase(), oo);
        }

        for (AggregateResult ar : [
            SELECT COUNT(Id), Owner.Username username
            FROM Opportunity
            WHERE Owner.Username IN :opportunitiesByUsername.keySet() AND CreatedDate = THIS_WEEK
            GROUP BY Owner.Username
        ]) {
            opportunitiesByUsername.get((String) ar.get('username')).recordCount = (Integer) ar.get('expr0');
        }

        for (OwnershipGroup__mdt og : OwnershipGroup__mdt.getAll().values()) {
            String username = String.isBlank(suffix) ? og.Username__c : og.Username__c + '.' + suffix;

            if (og.IsActive__c && opportunitiesByUsername.containsKey(username)) {
                if (groupsWithOwners.containsKey(og.Group__c)) {
                    groupsWithOwners.get(og.Group__c).put(
                        username, opportunitiesByUsername.get(username)
                    );
                } else {
                    groupsWithOwners.put(
                        og.Group__c,
                        new Map<String, OpportunityOwner>{username => opportunitiesByUsername.get(username)}
                    );
                }
            }
        }

        for (Opportunity o : opportunities) {
            String region = '01';

            if (accounts.containsKey(o.AccountId)) {
                String province = accounts.get(o.AccountId).Province__pc;

                if (provinces.containsKey(province)) {
                    region = provinces.get(province).Group__c;
                }
            }

            if (groupsWithOwners.containsKey(region)) {
                List<OpportunityOwner> owners = new List<OpportunityOwner>(groupsWithOwners.get(region).values());

                if (!owners.isEmpty()) {
                    owners.sort();
                    o.OwnerId = owners[0].ownerId;
                    owners[0].recordCount++;
                }
            }
        }
    }

    public class OpportunityOwner implements Comparable {
        Id ownerId;
        Integer recordCount;

        public Integer compareTo(Object compareTo) {
            OpportunityOwner oo = (OpportunityOwner) compareTo;

            if (recordCount == oo.recordCount) {
                return 0;
            }

            if (recordCount > oo.recordCount) {
                return 1;
            }

            return -1;
        }
    }

    public static void setPricebook(List<Opportunity> opportunities) {
        Map<String, Pricebook2> pricebooksByName = new Map<String, Pricebook2>();

        for (Pricebook2 pb : [
            SELECT Id, Name
            FROM Pricebook2
            WHERE IsActive = TRUE
        ]) {
            pricebooksByName.put(pb.Name, pb);
        }

        for (Opportunity o : opportunities) {
            if (
                (o.Source__c == '01' ||
                o.Source__c == '02' ||
                o.Source__c == '03' ||
                o.Source__c == '04' ||
                o.Source__c == '05' ||
                o.Source__c == '06') &&
                pricebooksByName.containsKey('Standard Price Book') &&
                String.isEmpty(o.Pricebook2Id)
            ) {
                o.Pricebook2Id = pricebooksByName.get('Standard Price Book').Id;
            }
        }
    }

    public static List<OpportunityLineItem> generateLineItems(List<Opportunity> opportunities) {
        Set<Id> pricebookIds = new Set<Id>();
        List<OpportunityLineItem> lineItems = new List<OpportunityLineItem>();

        for (Opportunity o : opportunities) {
            if (String.isNotEmpty(o.Pricebook2Id)) {
                pricebookIds.add(o.Pricebook2Id);
            }
        }

        Map<Id, Map<String, PricebookEntry>> productsByPricebook = new Map<Id, Map<String, PricebookEntry>>();

        List<PricebookEntry> pricebookEntries = new List<PricebookEntry>(
            [
                SELECT Id, Pricebook2Id, Product2.Name, UnitPrice
                FROM PricebookEntry
                WHERE Pricebook2Id IN :pricebookIds
            ]
        );

        for (PricebookEntry pe : pricebookEntries) {
            if (productsByPricebook.containsKey(pe.Pricebook2Id)) {
                if (productsByPricebook.get(pe.Pricebook2Id).containsKey(pe.Product2.Name)) {
                    continue;
                }

                productsByPricebook.get(pe.Pricebook2Id).put(pe.Product2.Name, pe);
                continue;
            }
            productsByPricebook.put(pe.Pricebook2Id, new Map<String, PricebookEntry>{ pe.Product2.Name => pe });
        }

        for (Opportunity o : opportunities) {
            if (String.isEmpty(o.Pricebook2Id) || !productsByPricebook.containsKey(o.Pricebook2Id)) {
                continue;
            }

            OpportunityLineItem li = new OpportunityLineItem(OpportunityId = o.Id, Quantity = 1);

            switch on o.Source__c {
                when '01','02','03','08' {
                    switch on o.Type {
                        when 'IP' {   
                            if (productsByPricebook.get(o.Pricebook2Id).containsKey('Incapacidad permanente')) {
                                li.PricebookEntryId = productsByPricebook.get(o.Pricebook2Id).get('Incapacidad permanente').Id;
                                li.TotalPrice = productsByPricebook.get(o.Pricebook2Id).get('Incapacidad permanente').UnitPrice;
                                lineItems.add(li);
                            }
                        }
                        when 'Despido' {
                            if (productsByPricebook.get(o.Pricebook2Id).containsKey('Despido')) {
                                li.PricebookEntryId = productsByPricebook.get(o.Pricebook2Id).get('Despido').Id;
                                li.TotalPrice = productsByPricebook.get(o.Pricebook2Id).get('Despido').UnitPrice;
                                lineItems.add(li);
                            }
                        }
                        when 'Complemento paternidad' {    
                            if (productsByPricebook.get(o.Pricebook2Id).containsKey('Complemento de paternidad 25')) {
                                li.PricebookEntryId = productsByPricebook.get(o.Pricebook2Id)
                                    .get('Complemento de paternidad 25')
                                    .Id;
                                li.TotalPrice = productsByPricebook.get(o.Pricebook2Id)
                                    .get('Complemento de paternidad 25')
                                    .UnitPrice;
                                lineItems.add(li);
                            }
                        }
                    }
                }            
                when '09' {
                    if (productsByPricebook.get(o.Pricebook2Id).containsKey('Despido')) {
                        li.PricebookEntryId = productsByPricebook.get(o.Pricebook2Id).get('Despido').Id;
                        li.TotalPrice = productsByPricebook.get(o.Pricebook2Id).get('Despido').UnitPrice;
                        lineItems.add(li);
                    }                  
                }                
            }
        }

        insert lineItems;
        return lineItems;
    }

    public static void setCallScript(List<Opportunity> opportunities) {
        Set<Id> accountIds = new Set<Id>();

        for (Opportunity o : opportunities) {
            if (String.isNotEmpty(o.AccountId)) {
                accountIds.add(o.AccountId);
            }
        }

        Map<Id, Account> accounts = new Map<Id, Account>(
            [
                SELECT Id, PersonBirthdate, RealAge__pc, Province__pc, Profession__pc, FirstName, LastName
                FROM Account
                WHERE Id IN :accountIds
            ]
        );

        for (Opportunity o : opportunities) {
            if (String.isEmpty(o.AccountId) || (String.isNotEmpty(o.AccountId) && !accounts.containsKey(o.AccountId))) {
                continue;
            }

            Account parentAccount = accounts.get(o.AccountId);

            o.CallScript__c = null;

            if (
                String.isBlank(parentAccount.FirstName) ||
                ((DateService.format(parentAccount.PersonBirthdate, 'dd-MM-yyyy') == null ||
                parentAccount.RealAge__pc == null ||
                String.isBlank(parentAccount.Province__pc)) && o.BuyerPersona__c != 'persona_16')
            ) {
                continue;
            }

            switch on o.BuyerPersona__c {
                when '01' {
                    o.CallScript__c =
                        parentAccount.FirstName +
                        ', tiene ' +
                        parentAccount.RealAge__pc +
                        ' años (' +
                        DateService.format(parentAccount.PersonBirthdate, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        '), es de ' +
                        parentAccount.Province__pc +
                        ', está en situación de "' +
                        o.WorkingSituation__c +
                        '",';
                    o.CallScript__c += ' desde ' + DateService.format(o.FechaBajaMedica__c, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        ' y trabaja de ' +
                        parentAccount.Profession__pc +
                        ' y la principal patología es ' +
                        o.MainDisease__c;
                    o.CallScript__c += '. Cotiza en ' + o.SStype__c;
                    o.CallScript__c += ' y ha cotizado ' + DecimalService.format(o.YearsWorked__c, 0) + ' años y ';
                    o.CallScript__c += DecimalService.format(o.WorkedYearsLast10__c, 0) + ' años en los últimos 10. ';
                    o.CallScript__c += 'Dice que es por ' + o.DissabiltyCause__c + '. ';

                    o.CallScript__c +=
                        '\n La Base Reguladora es de ' +
                        DecimalService.format(o.Regulatory_base__c, 2) +
                        ' €,';
                    o.CallScript__c +=
                        ' en caso de GI ' +
                        DecimalService.format(o.ResultadoGi__c, 2) +
                        ' €, IPA ' +
                        DecimalService.format(o.ResultadoIpa__c, 2) +
                        ' €, IPT ' +
                        DecimalService.format(o.ResultadoIpt__c, 2) +
                        ' €.';
                    o.CallScript__c +=
                        ' De concederse la GI ganaría antes de la jubilación ' +
                        DecimalService.format(o.GananciaTeoricaGranInvalidez__c, 2) +
                        ' €,';
                    o.CallScript__c +=
                        ' si fuera IPA ganaría ' +
                        DecimalService.format(o.GananciaTeoricaPermanenteAbsoluta__c, 2) +
                        ' € y en caso de IPT ' +
                        DecimalService.format(o.GananciaTeoricaPermanenteTotal__c, 2) +
                        ' €.';
                }
                when '03' {
                    o.CallScript__c =
                        parentAccount.FirstName +
                        ', tiene ' +
                        parentAccount.RealAge__pc +
                        ' años (' +
                        DateService.format(parentAccount.PersonBirthdate, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        '), es de ' +
                        parentAccount.Province__pc +
                        ' le reconocieron IP el ' +
                        DateService.format(o.NotificationDate__c, 'dd-MM-yyyy') +
                        '.';
                    o.CallScript__c += 'Tiene una incapacidad ' + o.ActualIPGrade__c;
                    o.CallScript__c +=
                        ' y trabaja de ' +
                        parentAccount.Profession__pc +
                        ' y la principal patología es ' +
                        o.MainDisease__c;
                    o.CallScript__c += 'Dice que es por ' + o.DissabiltyCause__c + '. ';
                    o.CallScript__c += ' y cobra ' + DecimalService.format(o.ImportePensionAnterior__c, 2);
                }
                when '04' {
                    if (o.TieneIpReconocida__c == '1') {
                        o.CallScript__c =
                            parentAccount.FirstName +
                            'tiene' +
                            parentAccount.RealAge__pc +
                            'años, es de ' +
                            parentAccount.Province__pc;
                        o.CallScript__c += ', actualmente SI tiene reconocido un grado de incapacidad.';
                        o.CallScript__c += ' Tenía reconocido un grado de ' + o.OriginalIP__c;
                        o.CallScript__c += ' y ahora tiene una ' + o.ActualIPGrade__c;
                        o.CallScript__c +=
                            ' Actualmente percibe ' + DecimalService.format(o.ImportePensionReconocido__c, 2);
                        o.CallScript__c +=
                            ' y el plazo para recurrir acaba el ' + DateService.format(o.FinePlazo__c, 'dd-MM-yyyy');
                        o.CallScript__c +=
                            ' Trabajaba de ' +
                            parentAccount.Profession__pc +
                            ' y la principal patología es ' +
                            o.MainDisease__c;
                        o.CallScript__c += ' La causa de incapacidad es ' + o.DissabiltyCause__c;
                    }

                    if (o.TieneIpReconocida__c == '0') {
                        o.CallScript__c =
                            parentAccount.FirstName +
                            'tiene' +
                            parentAccount.RealAge__pc +
                            'años, es de ' +
                            parentAccount.Province__pc;
                        o.CallScript__c += ', actualmente NO tiene reconocido un grado de incapacidad.';
                        o.CallScript__c += ' Tenía reconocido un grado de ' + o.OriginalIP__c;
                        o.CallScript__c += ' y ahora le han quitado la pensión';
                        o.CallScript__c +=
                            ' Cobraba ' +
                            DecimalService.format(o.ImportePensionAnterior__c, 2) +
                            'de pensión';
                        o.CallScript__c +=
                            ' y el plazo para recurrir acaba el ' + DateService.format(o.FinePlazo__c, 'dd-MM-yyyy');
                        o.CallScript__c +=
                            ' Trabajaba de ' +
                            parentAccount.Profession__pc +
                            ' y la principal patología es ' +
                            o.MainDisease__c;
                        o.CallScript__c += ' La causa de incapacidad es ' + o.DissabiltyCause__c;
                    }
                }
                when '08' {
                    o.CallScript__c =
                        parentAccount.FirstName +
                        ', tiene ' +
                        parentAccount.RealAge__pc +
                        ' años (' +
                        DateService.format(parentAccount.PersonBirthdate, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        '), es de ' +
                        parentAccount.Province__pc +
                        ', le han denegado la IP el ' +
                        DateService.format(o.NotificationDate__c, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        ', el plazo para recurrir le acaba el ' +
                        DateService.format(o.FinePlazo__c, 'dd-MM-yyyy') +
                        '.';
                    o.CallScript__c += ' Está en situación de "' + o.WorkingSituation__c + '",';
                    o.CallScript__c += ' desde ' + DateService.format(o.FechaBajaMedica__c, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        ' y trabaja de ' +
                        parentAccount.Profession__pc +
                        ' y la principal patología es ' +
                        o.MainDisease__c;
                    o.CallScript__c += '. Cotiza en ' + o.SStype__c;
                    o.CallScript__c += ' y ha cotizado ' + DecimalService.format(o.YearsWorked__c, 0) + ' años y ';
                    o.CallScript__c += DecimalService.format(o.WorkedYearsLast10__c, 0) + ' años en los últimos 10. ';
                    o.CallScript__c += 'Dice que es por ' + o.DissabiltyCause__c + '. ';

                    o.CallScript__c +=
                        '\n La Base Reguladora es de ' +
                        DecimalService.format(o.Regulatory_base__c, 2) +
                        ' €,';
                    o.CallScript__c +=
                        ' en caso de GI ' +
                        DecimalService.format(o.ResultadoGi__c, 2) +
                        ' €, IPA ' +
                        DecimalService.format(o.ResultadoIpa__c, 2) +
                        ' €, IPT ' +
                        DecimalService.format(o.ResultadoIpt__c, 2) +
                        ' €.';
                    o.CallScript__c +=
                        ' De concederse la GI ganaría antes de la jubilación ' +
                        DecimalService.format(o.GananciaTeoricaGranInvalidez__c, 2) +
                        ' €,';
                    o.CallScript__c +=
                        ' si fuera IPA ganaría ' +
                        DecimalService.format(o.GananciaTeoricaPermanenteAbsoluta__c, 2) +
                        ' € y en caso de IPT ' +
                        DecimalService.format(o.GananciaTeoricaPermanenteTotal__c, 2) +
                        ' €.';
                }
                when '09' {
                    o.CallScript__c =
                        parentAccount.FirstName +
                        ', tiene ' +
                        parentAccount.RealAge__pc +
                        ' años (' +
                        DateService.format(parentAccount.PersonBirthdate, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        '), es de ' +
                        parentAccount.Province__pc +
                        ', le han concedido la IP el ' +
                        DateService.format(o.NotificationDate__c, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        ', el plazo para recurrir le acaba el ' +
                        DateService.format(o.FinePlazo__c, 'dd-MM-yyyy') +
                        '.';
                    o.CallScript__c += 'Le han concedido una ' + o.ActualIPGrade__c;
                    o.CallScript__c +=
                        ' y trabaja de ' +
                        parentAccount.Profession__pc +
                        ' y la principal patología es ' +
                        o.MainDisease__c;
                    o.CallScript__c += 'Dice que es por ' + o.DissabiltyCause__c + '. ';
                    o.CallScript__c += ' y cobra ' + DecimalService.format(o.ImportePensionReconocido__c, 2);
                }
                when '11' {
                    o.CallScript__c =
                        parentAccount.FirstName +
                        ', tiene ' +
                        parentAccount.RealAge__pc +
                        ' años (' +
                        DateService.format(parentAccount.PersonBirthdate, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        '), es de ' +
                        parentAccount.Province__pc +
                        ', está en situación de "' +
                        o.WorkingSituation__c +
                        '",';
                    o.CallScript__c += ' desde ' + DateService.format(o.FechaBajaMedica__c, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        ' y trabaja de ' +
                        parentAccount.Profession__pc +
                        ' y la principal patología es ' +
                        o.MainDisease__c;
                    o.CallScript__c += ' Fue por accidente de trabajo.';

                    o.CallScript__c +=
                        '\n La Base Reguladora es de ' +
                        DecimalService.format(o.Regulatory_base__c, 2) +
                        ' €,';
                    o.CallScript__c +=
                        ' en caso de GI ' +
                        DecimalService.format(o.ResultadoGi__c, 2) +
                        ' €, IPA ' +
                        DecimalService.format(o.ResultadoIpa__c, 2) +
                        ' €, IPT ' +
                        DecimalService.format(o.ResultadoIpt__c, 2) +
                        ' €.';
                    o.CallScript__c +=
                        ' De concederse la GI ganaría antes de la jubilación ' +
                        DecimalService.format(o.GananciaTeoricaGranInvalidez__c, 2) +
                        ' €,';
                    o.CallScript__c +=
                        ' si fuera IPA ganaría ' +
                        DecimalService.format(o.GananciaTeoricaPermanenteAbsoluta__c, 2) +
                        ' € y en caso de IPT ' +
                        DecimalService.format(o.GananciaTeoricaPermanenteTotal__c, 2) +
                        ' €.';
                }
                /*
                when 'persona_16' {
                    o.CallScript__c = parentAccount.FirstName + ' ' + parentAccount.LastName + ', con ' + o.Prestacion_Paternidad__pc + ' en fecha ' + o.Fecha_paternidad__pc;
                    o.CallScript__c += ' con ' + o.Numero_hijos_paternidad__pc + ' hijo/s y cobra una pensión de ' + o.CurrentBenefitAmount__pc + ' €. ';

                    switch on o.CallPreference__pc {
                        when '01' {
                            o.CallScript__c += 'Ha seleccionado que le llames por la mañano.';
                        }
                        when '02' {
                            o.CallScript__c += 'Ha seleccionado que le llames por la tarde.';
                        }
                        when '03' {
                            o.CallScript__c += 'Ha seleccionado que le llames en horario indiferente.';
                        }
                        when null {
                            o.CallScript__c += 'Ha seleccionado llamar.';
                        }
                    }
                }
                */
                when '99' {
                    o.CallScript__c =
                        parentAccount.FirstName +
                        ', tiene ' +
                        parentAccount.RealAge__pc +
                        ' años (' +
                        DateService.format(parentAccount.PersonBirthdate, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        '), es de ' +
                        parentAccount.Province__pc +
                        ', está en situación de "' +
                        o.WorkingSituation__c +
                        '",';
                    o.CallScript__c += ' desde ' + DateService.format(o.FechaBajaMedica__c, 'dd-MM-yyyy');
                    o.CallScript__c +=
                        ' y trabaja de ' +
                        parentAccount.Profession__pc +
                        ' y la principal patología es ' +
                        o.MainDisease__c;
                    o.CallScript__c += '. Cotiza en ' + o.SStype__c;
                    o.CallScript__c += ' y ha cotizado ' + DecimalService.format(o.YearsWorked__c, 0) + ' años y ';
                    o.CallScript__c += DecimalService.format(o.WorkedYearsLast10__c, 0) + ' años en los últimos 10. ';
                    o.CallScript__c += 'Dice que es por ' + o.DissabiltyCause__c + '. ';

                    o.CallScript__c +=
                        '\n La Base Reguladora es de ' +
                        DecimalService.format(o.Regulatory_base__c, 2) +
                        ' €,';
                    o.CallScript__c +=
                        ' en caso de GI ' +
                        DecimalService.format(o.ResultadoGi__c, 2) +
                        ' €, IPA ' +
                        DecimalService.format(o.ResultadoIpa__c, 2) +
                        ' €, IPT ' +
                        DecimalService.format(o.ResultadoIpt__c, 2) +
                        ' €.';
                    o.CallScript__c +=
                        ' De concederse la GI ganaría antes de la jubilación ' +
                        DecimalService.format(o.GananciaTeoricaGranInvalidez__c, 2) +
                        ' €,';
                    o.CallScript__c +=
                        ' si fuera IPA ganaría ' +
                        DecimalService.format(o.GananciaTeoricaPermanenteAbsoluta__c, 2) +
                        ' € y en caso de IPT ' +
                        DecimalService.format(o.GananciaTeoricaPermanenteTotal__c, 2) +
                        ' €.';
                }
            }
        }
    }

    public static void setName(List<Opportunity> opportunities) {
        Set<Id> accountIds = new Set<Id>();

        for (Opportunity o : opportunities) {
            if (String.isNotBlank(o.AccountId)) {
                accountIds.add(o.AccountId);
            }
        }

        Map<Id, Account> accounts = new Map<Id, Account>(
            [
                SELECT Id, LastName
                FROM Account
                WHERE Id IN :accountIds
            ]
        );

        for (Opportunity o : opportunities) {
            switch on o.Source__c {
                when '01','02','03','08' {
                    o.Name = o.Type;                       
                }
            }

            if (String.isNotEmpty(o.Source__c) && o.Source__c != '09') {
                o.Name += ' ' + System.now().format('dd/MM/yyyy') + ' ';
                if (String.isNotEmpty(o.AccountId) && accounts.containsKey(o.AccountId)) {
                    o.Name += accounts.get(o.AccountId).LastName;
                }
            }
        }        
    }

    public static void setCloseDate(List<Opportunity> opportunities, Map<Id, Opportunity> priorValues) {
        for (Opportunity o : opportunities) {
            if (
                new List<String>{'Closed Won', 'Closed Lost'}.contains(o.StageName) &&
                o.StageName != priorValues.get(o.Id)?.StageName
            ) {
                o.CloseDate = System.today();
            }
        }
    }

    public static void preventDeleteOnCadence(List<Opportunity> opportunities) {
        Set<Id> opportunityIds = new Set<Id>();
        for (Opportunity o : opportunities) {
            opportunityIds.add(o.Id);
        }

        /*Map<Id, AggregateResult> results = new Map<Id, AggregateResult>([
            SELECT RelatedToId Id, COUNT(Id)
            FROM ActionCadenceTracker
            WHERE RelatedToId IN :opportunityIds AND IsTrackerActive = true
            GROUP BY RelatedToId
        ]);

        for (Opportunity o : opportunities) {
            if (results.containsKey(o.Id)) {
                o.addError('No se puede borrar una oportunidad asociada a una cadencia');
            }
        }*/
    }

    public static void unenrollOpportunities(List<Opportunity> opportunities, Map<Id, Opportunity> priorValues) {
        Set<Id> opportunityIds = new Set<Id>();

        for (Opportunity o : opportunities) {
            if (
                o.StageName == 'Closed Lost' &&
                o.StageName != priorValues.get(o.Id)?.StageName
            ) {
                opportunityIds.add(o.Id);
            }
        }

        //EnrollTargetIntoSalesCadenceService.unenrollOpportunities(opportunityIds);
    }

    @InvocableMethod(label='Insert Opportunities in System Mode' category= 'Opportunity')
    public static void upsertOpportunity(List<Opportunity> opportunities) {
        upsert opportunities;
    }
}