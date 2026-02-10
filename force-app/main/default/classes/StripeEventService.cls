global without sharing class StripeEventService {
    public static PaymentService.PaymentServiceInterface paymentSrv = new PaymentService.PaymentServiceImpl();
    public static RevisoPedidoService.RevisoPedidoServiceInterface pedidoSrv = new RevisoPedidoService.RevisoPedidoServiceImpl();
    public static StripeSubscriptionService.StripeSubscriptionServiceInterface subscrSrv = new StripeSubscriptionService.StripeSubscriptionServiceImpl();
    
    public static void handleInvoicePaid(Map<String,Object> inv) {
        
        String opportunityId   = extractOpportunityId(inv);
        String customerId      = extractId(inv != null ? inv.get('customer') : null);
        String subscriptionId  = extractSubscriptionId(inv);
        String chargeId        = extractChargeId(inv);
        String paymentIntentId = extractId(inv != null ? inv.get('payment_intent') : null);
        String invoiceId       = extractId(inv != null ? inv.get('id') : null);
        
        Decimal amountPaid = calculateNetAmount(inv);
        String priceId     = extractPriceId(inv);
        
        if (String.isBlank(opportunityId) || String.isBlank(customerId) || String.isBlank(subscriptionId)) {
            System.debug('InvoicePaid: faltan datos obligatorios, se ignora');
            return;
        }
        
        Opportunity opp = fetchOpportunity(opportunityId);
        if (opp == null || opp.AccountId == null) {
            System.debug('InvoicePaid: oportunidad o cuenta inexistente ' + opportunityId);
            return;
        }
        
        Account account = fetchAccount(opp.AccountId);
        if (account == null) {
            System.debug('InvoicePaid: no se pudo cargar la cuenta ' + opp.AccountId);
            return;
        }

        
        fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
        new List<Schema.SObjectType>{
            Schema.Account.SObjectType,
            Schema.Opportunity.SObjectType,
            Schema.OpportunityLineItem.SObjectType,
            Schema.StripeSubscription__c.SObjectType
        });
        
        RevisoPedidoService.CreationRevisoDTO pedDto = new RevisoPedidoService.CreationRevisoDTO();
        pedDto.accountId        = opp.AccountId;
        pedDto.personAccountId  = account.PersonContactId;
        pedDto.oportunidadId    = opp.Id;
        pedDto.precio           = amountPaid;
        pedDto.asesorId         = opp.OwnerId;
        pedDto.ownerId          = opp.OwnerId;
        pedDto.abogadoId        = opp.OwnerId;
        pedDto.provincia        = account.Province__pc;
        pedDto.departamento     = '1 - Barcelona';
        pedDto.fechaPedido      = System.today();
        pedDto.claseServicio    = 'Premium';
        pedDto.situacionPago    = 'Cobrado';
        pedDto.nombre           = 'Pedido Premium ' + System.now().format('yyyy-MM-dd') + ' ' + account.LastName;
        pedDto.stripeChargeId   = chargeId;
        
        Map<String,Object> pedRes = pedidoSrv.createAndCommit(pedDto);
        Id pedidoId = firstIdFromResult(pedRes, 'pedidoIds');
        if (pedidoId == null) {
            System.debug('InvoicePaid: error creando pedido ' + pedRes);
            return;
        }
        
        PaymentService.PaymentDTO payDto = new PaymentService.PaymentDTO();
        payDto.accountId    = opp.AccountId;
        payDto.pedidoId     = pedidoId;
        payDto.amount       = pedDto.precio;
        payDto.paymentDate  = System.today();
        payDto.status       = '01';
        payDto.paymentMethod= 'Tarjeta de Crédito';
        payDto.extras.put('Origin__c', 'Stripe');
        
        Map<String,Object> payRes = paymentSrv.createAndCommit(payDto);
        Boolean paySuccess = payRes != null && payRes.get('success') != null ? (Boolean) payRes.get('success') : false;
        Id paymentId = firstIdFromResult(payRes, 'paymentIds');

        Boolean shouldProvision = !opp.IsClosed && account.PersonContactId != null;
        Boolean queuedStripeJob = false;
        if (paySuccess && paymentId != null) {
            System.enqueueJob(new StripeFeeSyncJob(
                paymentId,
                chargeId,
                paymentIntentId,
                invoiceId,
                shouldProvision ? account.Id : null,
                true
            ));
            queuedStripeJob = true;
        } else {
            System.debug('InvoicePaid: no se pudo crear Payment, se omite sincronización con Stripe. Respuesta: ' + payRes);
        }
        
        if (!opp.IsClosed) {
            
            uow.registerDirty(new Account(
                Id                        = account.Id,
            StripeId__pc              = customerId,
            LifecycleStageHubspot__pc = 'customer',
            CampmanyPremiumUser__pc   = 'Active',
            CRM2MC__pc                = true,
            CRMtoMC__c                = true
                ));
            
            uow.registerDirty(new Opportunity(
                Id        = opp.Id,
            CloseDate = System.today(),
            StageName = 'Closed Won'
                ));
            
            if (!opp.OpportunityLineItems.isEmpty()) {
                OpportunityLineItem oli = opp.OpportunityLineItems[0];
                uow.registerDirty(new OpportunityLineItem(
                    Id        = oli.Id,
                UnitPrice = amountPaid
                    ));
            }
            
            StripeSubscriptionService.UpsertDTO subDto = new StripeSubscriptionService.UpsertDTO();
            subDto.accountId       = opp.AccountId;
            subDto.opportunityId   = opp.Id;
            subDto.stripeId        = subscriptionId;
            subDto.planName        = extractPlanName(inv);
            subDto.amount          = amountPaid;
            subDto.startDate       = extractPeriodStart(inv);
            subDto.nextRenewalDate = extractPeriodEnd(inv);
            subDto.status          = StripeSubscriptionService.SubscriptionStatus.Activo;
            
            subscrSrv.upsertSubscription(subDto, uow);
            
            uow.commitWork();
            
            if (account.PersonContactId != null && !queuedStripeJob) {
                WebhookBridge.enqueueAsApi(account.Id, true);
            }
            return;
        }
        
        if (String.isBlank(priceId)) return;
        
        PricebookEntry pbe = [
            SELECT Id
            FROM   PricebookEntry
            WHERE  StripePriceId__c = :priceId
            LIMIT  1
        ];
        if (pbe == null) return;
        
        uow.registerNew(new OpportunityLineItem(
            Quantity         = 1,
        TotalPrice       = amountPaid,
        PricebookEntryId = pbe.Id,
        OpportunityId    = opp.Id
            ));
        uow.commitWork();
    }
    
    
    public static void handleChargeRefunded(Map<String,Object> charge) {
        
        try {
            Map<String,Object> chargeObj;
            if (charge.containsKey('data')) {
                Map<String,Object> data = (Map<String,Object>) charge.get('data');
                chargeObj = (Map<String,Object>) data.get('object');
            } else {
                chargeObj = charge;
            }
            if (chargeObj == null) return;
            String chargeId = (String) chargeObj.get('id');
            if (String.isBlank(chargeId)) return;
            
            List<RevisoPedido__c> pedidos = [
            SELECT Id, SituacionPago__c
            FROM   RevisoPedido__c
            WHERE  StripeChargeId__c = :chargeId
            LIMIT  1
        ];
            if (pedidos.isEmpty()) return;
            
            RevisoPedido__c pedido = pedidos[0];
            pedido.SituacionPago__c = 'Devuelto';
            update pedido;
            
            List<Payment__c> paymentsToUpdate = new List<Payment__c>();
            for (Payment__c payment : [
                SELECT Id, Status__c
                FROM Payment__c
                WHERE Pedido__c = :pedido.Id
            ]) {
                if (payment.Status__c != 'Devuelto') {
                    paymentsToUpdate.add(new Payment__c(
                        Id = payment.Id,
                        //Status__c = 'Devuelto',
                        Rectified__c = true
                    ));
                }
            }
            if (!paymentsToUpdate.isEmpty()) {
                update paymentsToUpdate;
            }
            
        } catch (Exception e) {
            System.debug('ChargeRefunded ERROR: ' + e);
            throw e;
        }
        
    }
    
    public static void handleChargeDisputeClosed(Map<String,Object> dispute) {
        try {
            Map<String,Object> disputeObj;
            if (dispute.containsKey('data')) {
                Map<String,Object> data = (Map<String,Object>) dispute.get('data');
                disputeObj = (Map<String,Object>) data.get('object');
            } else {
                disputeObj = dispute;
            }
            if (disputeObj == null) return;
            
            String chargeId = (String) disputeObj.get('charge');
            if (String.isBlank(chargeId)) return;

            Decimal disputeFee = extractDisputeFee(disputeObj);
            
            List<RevisoPedido__c> pedidos = [
                SELECT Id, SituacionPago__c
                FROM   RevisoPedido__c
                WHERE  StripeChargeId__c = :chargeId
                LIMIT  1
            ];
            if (pedidos.isEmpty()) return;
            
            RevisoPedido__c pedido = pedidos[0];
            pedido.SituacionPago__c = 'Devuelto';
            update pedido;
            
            List<Payment__c> paymentsToUpdate = new List<Payment__c>();
            for (Payment__c payment : [
                SELECT Id, Status__c
                FROM Payment__c
                WHERE Pedido__c = :pedido.Id
            ]) {
                Payment__c updatePayment = new Payment__c(
                    Id = payment.Id,
                    //Status__c = 'Devuelto',
                    Rectified__c = true
                );
                if (disputeFee != null) {
                    updatePayment.Stripe_Dispute_Fee__c = disputeFee;
                }
                paymentsToUpdate.add(updatePayment);
            }
            if (!paymentsToUpdate.isEmpty()) {
                update paymentsToUpdate;
            }
            
        } catch (Exception e) {
            System.debug('ChargeDisputeClosed ERROR: ' + e);
            throw e;
        }
    }
    
    public static void handleSubscriptionDeleted(Map<String,Object> sub) {
        try {
            Map<String,Object> subObj;
            if (sub.containsKey('data')) {
                Map<String,Object> data = (Map<String,Object>) sub.get('data');
                subObj = (Map<String,Object>) data.get('object');
            } else {
                subObj = sub;
            }
            if (subObj == null) return;
            String subscriptionId = (String) subObj.get('id');
            String customerId     = (String) subObj.get('customer');
            
            if (String.isBlank(subscriptionId) || String.isBlank(customerId)) return;
            
            StripeSubscriptionSelector subscriptionSelector = new StripeSubscriptionSelector();
            List<StripeSubscription__c> subsAEliminar =
            subscriptionSelector.selectByStripeId(new Set<String>{ subscriptionId });
            
            Account acc = null;
            List<Account> accounts = new AccountSelector().selectByStripeCustomerId(new Set<String>{ customerId });
            if (!accounts.isEmpty()) {
                acc = accounts[0];
            }
            
            List<StripeSubscription__c> subsActivas = new List<StripeSubscription__c>();
            if (acc != null) {
                subsActivas = subscriptionSelector.selectActiveByAccountIdExcludingStripeId(
                new Set<Id>{ acc.Id },
                subscriptionId
                    );
            }
            
            if (!subsAEliminar.isEmpty()) {
                for (StripeSubscription__c s : subsAEliminar) {
                    s.EndDate__c = System.today();
                }
                update subsAEliminar;
            }
            
            if (acc != null && subsActivas.isEmpty()) {
                update new Account(
                    Id                      = acc.Id,
                CampmanyPremiumUser__pc = 'Inactive',
                OnboardingComplete__pc  = false
                    );
                
                if (acc.PersonContactId != null) {
                    WebhookBridge.enqueueAsApi(acc.Id, false);
                }
            }
            
        } catch (Exception e) {
            System.debug('SubscriptionDeleted ERROR: ' + e);
            throw e;
        }
    }
    
    
    
    private static Opportunity fetchOpportunity(String opportunityId) {
        if (String.isBlank(opportunityId)) {
            return null;
        }
        List<Opportunity> opps = [
            SELECT Id, IsClosed, OwnerId, AccountId,
                   (SELECT Id FROM OpportunityLineItems ORDER BY CreatedDate DESC LIMIT 1)
            FROM   Opportunity
            WHERE  Id = :opportunityId
            LIMIT  1
        ];
        return opps.isEmpty() ? null : opps[0];
    }
    
    private static Account fetchAccount(Id accountId) {
        if (accountId == null) {
            return null;
        }
        List<Account> accounts = new AccountSelector().selectByIdGuestUser(new Set<Id>{ accountId });
        return accounts.isEmpty() ? null : accounts[0];
    }
    
    private static Decimal calculateNetAmount(Map<String,Object> inv) {
        if (inv == null || !inv.containsKey('amount_paid')) {
            return 0;
        }

        Object rawAmount = inv.get('amount_paid');
        Decimal amountCents;
        if (rawAmount instanceof Decimal) {
            amountCents = (Decimal) rawAmount;
        } else {
            try {
                amountCents = Decimal.valueOf(String.valueOf(rawAmount));
            } catch (Exception e) {
                System.debug('InvoicePaid: no se pudo interpretar amount_paid=' + rawAmount);
                return 0;
            }
        }

        Decimal baseAmount = amountCents / 100;
        return baseAmount.setScale(2, System.RoundingMode.HALF_UP);
    }
    
    private static Id firstIdFromResult(Map<String,Object> result, String key) {
        if (result == null || String.isBlank(key) || !result.containsKey(key)) {
            return null;
        }
        try {
            List<Id> ids = (List<Id>) result.get(key);
            return (ids != null && !ids.isEmpty()) ? ids[0] : null;
        } catch (Exception e) {
            System.debug('InvoicePaid: no se pudo convertir la lista de ' + key + ' a List<Id>: ' + e.getMessage());
            return null;
        }
    }
    
    private static String extractOpportunityId(Map<String, Object> obj) {
        if (obj == null) return null;
        if (obj.containsKey('metadata')) {
            Map<String,Object> md = (Map<String,Object>) obj.get('metadata');
            if (md != null && md.containsKey('opportunity_id')) {
                return (String) md.get('opportunity_id');
            }
        }
        if (obj.containsKey('parent')) {
            Map<String,Object> parent = (Map<String,Object>) obj.get('parent');
            if (parent != null && parent.containsKey('subscription_details')) {
                Map<String,Object> sd = (Map<String,Object>) parent.get('subscription_details');
                if (sd != null && sd.containsKey('metadata')) {
                    Map<String,Object> md2 = (Map<String,Object>) sd.get('metadata');
                    if (md2 != null && md2.containsKey('opportunity_id')) {
                        return (String) md2.get('opportunity_id');
                    }
                }
            }
        }
        if (obj.containsKey('lines')) {
            Map<String,Object> lines = (Map<String,Object>) obj.get('lines');
            if (lines != null && lines.containsKey('data')) {
                for (Object liObj : (List<Object>) lines.get('data')) {
                    Map<String,Object> li = (Map<String,Object>) liObj;
                    if (li.containsKey('metadata')) {
                        Map<String,Object> md3 = (Map<String,Object>) li.get('metadata');
                        if (md3 != null && md3.containsKey('opportunity_id')) {
                            return (String) md3.get('opportunity_id');
                        }
                    }
                }
            }
        }
        return null;
    }
    
    
    private static String extractPriceId(Map<String, Object> obj) {
        if (obj == null || !obj.containsKey('lines')) return null;
        
        Map<String, Object> lines = (Map<String, Object>) obj.get('lines');
        if (lines == null || !lines.containsKey('data')) return null;
        
        for (Object itemObj : (List<Object>) lines.get('data')) {
            Map<String, Object> item = (Map<String, Object>) itemObj;
            
            if (item.containsKey('price')) {
                Map<String, Object> price = (Map<String, Object>) item.get('price');
                String id = (String) price.get('id');
                if (!String.isBlank(id)) return id;
            }
            
            if (item.containsKey('pricing')) {
                Map<String, Object> pricing = (Map<String, Object>) item.get('pricing');
                if (pricing != null && pricing.containsKey('price_details')) {
                    Map<String, Object> pd = (Map<String, Object>) pricing.get('price_details');
                    String id = (String) pd.get('price');
                    if (!String.isBlank(id)) return id;
                }
            }
        }
        return null;
    }

    private static Decimal extractDisputeFee(Map<String,Object> disputeObj) {
        if (disputeObj == null) return null;
        
        List<Object> btList = (List<Object>) disputeObj.get('balance_transactions');
        if (btList != null && !btList.isEmpty()) {
            Map<String,Object> tx = (Map<String,Object>) btList[0];
            if (tx != null) {
                Decimal fee = amountFromCents(tx.get('fee'));
                if (fee != null) return fee;
                
                List<Object> feeDetails = (List<Object>) tx.get('fee_details');
                if (feeDetails != null && !feeDetails.isEmpty()) {
                    Map<String,Object> fd = (Map<String,Object>) feeDetails[0];
                    Decimal feeFromDetails = amountFromCents(fd != null ? fd.get('amount') : null);
                    if (feeFromDetails != null) return feeFromDetails;
                }
            }
        }
        
        return amountFromCents(disputeObj.get('fee'));
    }
    
    private static String extractSubscriptionId(Map<String,Object> inv) {
        if (inv == null) return null;
        
        String direct = extractId(inv.get('subscription'));
        if (!String.isBlank(direct)) return direct;
        
        if (inv.containsKey('parent')) {
            Map<String,Object> parent = (Map<String,Object>) inv.get('parent');
            if (parent != null && parent.containsKey('subscription_details')) {
                Map<String,Object> sd = (Map<String,Object>) parent.get('subscription_details');
                String parentSub = extractId(sd == null ? null : sd.get('subscription'));
                if (!String.isBlank(parentSub)) return parentSub;
            }
        }
        if (inv.containsKey('lines')) {
            Map<String,Object> lines = (Map<String,Object>) inv.get('lines');
            for (Object liObj : (List<Object>) lines.get('data')) {
                Map<String,Object> li = (Map<String,Object>) liObj;
                if (li.containsKey('parent')) {
                    Map<String,Object> parent = (Map<String,Object>) li.get('parent');
                    if (parent.containsKey('subscription_item_details')) {
                        Map<String,Object> sid = (Map<String,Object>) parent.get('subscription_item_details');
                        String viaLine = extractId(sid == null ? null : sid.get('subscription'));
                        if (!String.isBlank(viaLine)) return viaLine;
                    }
                }
            }
        }
        return null;
    }
    
    private static String extractChargeId(Map<String,Object> inv) {
        if (inv == null) return null;
        String charge = extractId(inv.get('charge'));
        if (!String.isBlank(charge)) return charge;
        return extractId(inv.get('payment_intent'));
    }
    
    private static String extractPlanName(Map<String,Object> inv) {
        if (inv == null) return null;
        Map<String,Object> price = extractFirstLinePrice(inv);
        if (price != null) {
            Map<String,Object> md = (Map<String,Object>) price.get('metadata');
            if (md != null) {
                String title = (String) md.get('title');
                if (!String.isBlank(title)) return title;
            }
        }
        return null;
    }
    
    private static Date extractPeriodStart(Map<String,Object> inv) {
        Map<String,Object> li = extractFirstLine(inv);
        if (li != null && li.containsKey('period')) {
            Map<String,Object> period = (Map<String,Object>) li.get('period');
            if (period != null && period.containsKey('start')) {
                return fromEpochToDate(period.get('start'));
            }
        }
        if (inv != null && inv.containsKey('period_start')) {
            return fromEpochToDate(inv.get('period_start'));
        }
        return Date.today();
    }
    
    private static Date extractPeriodEnd(Map<String,Object> inv) {
        Map<String,Object> li = extractFirstLine(inv);
        if (li != null && li.containsKey('period')) {
            Map<String,Object> period = (Map<String,Object>) li.get('period');
            if (period != null && period.containsKey('end')) {
                return fromEpochToDate(period.get('end'));
            }
        }
        if (inv != null && inv.containsKey('period_end')) {
            return fromEpochToDate(inv.get('period_end'));
        }
        return null;
    }
    
    private static Map<String,Object> extractFirstLine(Map<String,Object> inv) {
        if (inv == null) return null;
        if (inv.containsKey('lines')) {
            Map<String,Object> lines = (Map<String,Object>) inv.get('lines');
            if (lines != null && lines.containsKey('data')) {
                List<Object> data = (List<Object>) lines.get('data');
                if (data != null && !data.isEmpty()) {
                    return (Map<String,Object>) data[0];
                }
            }
        }
        return null;
    }
    
    private static Map<String,Object> extractFirstLinePrice(Map<String,Object> inv) {
        Map<String,Object> li = extractFirstLine(inv);
        return li == null ? null : (Map<String,Object>) li.get('price');
    }

    private static Decimal amountFromCents(Object raw) {
        if (raw == null) return null;
        try {
            Decimal cents = Decimal.valueOf(String.valueOf(raw));
            return (cents / 100).setScale(2, System.RoundingMode.HALF_UP).abs();
        } catch (Exception e) {
            System.debug('amountFromCents parse error: ' + e.getMessage());
            return null;
        }
    }
    
    private static String extractId(Object raw) {
        if (raw == null) return null;
        if (raw instanceof String) {
            String str = (String) raw;
            return String.isBlank(str) ? null : str;
        }
        if (raw instanceof Map<String, Object>) {
            Map<String, Object> asMap = (Map<String, Object>) raw;
            Object idValue = asMap.get('id');
            if (idValue instanceof String && !String.isBlank((String) idValue)) {
                return (String) idValue;
            }
        }
        return null;
    }
    
    private static Date fromEpochToDate(Object epochSeconds) {
        if (epochSeconds == null) return null;
        
        Long sec;
        if (epochSeconds instanceof Integer) {
            sec = Long.valueOf(String.valueOf(epochSeconds));
        } else if (epochSeconds instanceof Long) {
            sec = (Long) epochSeconds;
        } else if (epochSeconds instanceof Decimal) {
            sec = ((Decimal) epochSeconds).longValue();
        } else {
            sec = Long.valueOf(String.valueOf(epochSeconds));
        }
        
        Integer s = Integer.valueOf(String.valueOf(sec));
        Datetime dt = Datetime.newInstance(1970, 1, 1, 0, 0, 0).addSeconds(s);
        return dt.date();
    }
    
}