public without sharing class StripeWebhookProcessor implements Queueable {

    private final String rawPayload;

    public StripeWebhookProcessor(String rawPayload) {
        this.rawPayload = rawPayload;
    }

    public static Id enqueue(String payload) {
        if (String.isBlank(payload)) return null;
        return System.enqueueJob(new StripeWebhookProcessor(payload));
    }

    public void execute(QueueableContext qc) {
        Id jobId = (qc == null) ? null : qc.getJobId();

        Map<String, Object> evt;
        try {
            evt = (Map<String, Object>) JSON.deserializeUntyped(rawPayload);
        } catch (Exception parseEx) {
            reportError('parse_payload', parseEx, null, jobId);
            throw parseEx;
        }
        if (evt == null) {
            reportError('empty_event', new AuraHandledException('Stripe event payload vacío'), null, jobId);
            return;
        }

        System.debug(LoggingLevel.INFO, 'StripeWebhookProcessor handling event → ' + evt);

        String type = (String) evt.get('type');

    
        Map<String, Object> data   = asMap(evt.get('data'));
        Map<String, Object> obj    = asMap(data != null ? data.get('object') : null);
        Map<String, Object> objectRoot = asMap(evt.get('object')); 

        if (obj == null) {
            obj = objectRoot != null ? objectRoot : evt;
        }

        if (String.isBlank(type)) {
            if (looksLikeInvoice(obj) && 'paid'.equalsIgnoreCase((String)obj.get('status'))) {
                type = 'invoice.paid';
            }
            else if (looksLikeCharge(obj) && hasRefundedFlag(obj)) {
                type = 'charge.refunded';
            }
            else if (looksLikeSubscription(obj) && isDeletedSubscription(evt, obj)) {
                type = 'customer.subscription.deleted';
            }
        }

        if (String.isBlank(type)) {
            reportError('missing_type', new AuraHandledException('Stripe event sin tipo (y no se pudo inferir)'), evt, jobId);
            return;
        }

        try {
            switch on type {
                when 'invoice.paid' {
                    Map<String, Object> invoice = coerceToInvoice(obj, objectRoot, evt);
                    StripeEventService.handleInvoicePaid(invoice);
                }
                when 'charge.refunded' {
                    Map<String, Object> charge = coerceToCharge(obj, objectRoot, evt);
                    StripeEventService.handleChargeRefunded(charge);
                }
                when 'charge.dispute.closed' {
                    Map<String, Object> dispute = coerceToCharge(obj, objectRoot, evt);
                    StripeEventService.handleChargeDisputeClosed(dispute);
                }
                when 'customer.subscription.deleted' {
                    Map<String, Object> subscription = coerceToSubscription(obj, objectRoot, evt);
                    StripeEventService.handleSubscriptionDeleted(subscription);
                }
                when else {
                    System.debug(LoggingLevel.INFO, 'StripeWebhookProcessor ignoring event type → ' + type);
                }
            }
        } catch (Exception ex) {
            reportError('process_' + type, ex, evt, jobId);
            throw ex;
        }
    }


    private static Map<String, Object> asMap(Object o) {
        return (o instanceof Map<String, Object>) ? (Map<String, Object>) o : null;
    }

    private static Boolean looksLikeInvoice(Map<String, Object> m) {
        if (m == null) return false;
        String kind = (String) m.get('object');
        if ('invoice'.equalsIgnoreCase(kind)) return true;
        return m.containsKey('lines') && m.containsKey('status') && m.containsKey('amount_paid');
    }

    private static Boolean looksLikeCharge(Map<String, Object> m) {
        if (m == null) return false;
        String kind = (String) m.get('object');
        return 'charge'.equalsIgnoreCase(kind) || m.containsKey('refunded') || m.containsKey('amount_captured');
    }

    private static Boolean looksLikeSubscription(Map<String, Object> m) {
        if (m == null) return false;
        String kind = (String) m.get('object');
        return 'subscription'.equalsIgnoreCase(kind) || m.containsKey('items');
    }

    private static Boolean hasRefundedFlag(Map<String, Object> charge) {
        if (charge == null) return false;
        Object r = charge.get('refunded');
        return (r instanceof Boolean) ? (Boolean) r : false;
    }

    private static Boolean isDeletedSubscription(Map<String, Object> evt, Map<String, Object> maybeSub) {
        if (evt != null && 'customer.subscription.deleted'.equals(evt.get('type'))) return true;
        Object deleted = maybeSub != null ? maybeSub.get('deleted') : null;
        return (deleted instanceof Boolean) ? (Boolean) deleted : false;
    }

    private static Map<String, Object> coerceToInvoice(Map<String, Object> preferred, Map<String, Object> objectRoot, Map<String, Object> evt) {
        if (looksLikeInvoice(preferred)) return preferred;
        if (looksLikeInvoice(objectRoot)) return objectRoot;
        Map<String, Object> data = asMap(evt.get('data'));
        Map<String, Object> inData = asMap(data != null ? data.get('object') : null);
        if (looksLikeInvoice(inData)) return inData;
        return preferred != null ? preferred : objectRoot != null ? objectRoot : evt;
    }

    private static Map<String, Object> coerceToCharge(Map<String, Object> preferred, Map<String, Object> objectRoot, Map<String, Object> evt) {
        if (looksLikeCharge(preferred)) return preferred;
        if (looksLikeCharge(objectRoot)) return objectRoot;
        Map<String, Object> data = asMap(evt.get('data'));
        Map<String, Object> inData = asMap(data != null ? data.get('object') : null);
        if (looksLikeCharge(inData)) return inData;
        return preferred != null ? preferred : objectRoot != null ? objectRoot : evt;
    }

    private static Map<String, Object> coerceToSubscription(Map<String, Object> preferred, Map<String, Object> objectRoot, Map<String, Object> evt) {
        if (looksLikeSubscription(preferred)) return preferred;
        if (looksLikeSubscription(objectRoot)) return objectRoot;
        Map<String, Object> data = asMap(evt.get('data'));
        Map<String, Object> inData = asMap(data != null ? data.get('object') : null);
        if (looksLikeSubscription(inData)) return inData;
        return preferred != null ? preferred : objectRoot != null ? objectRoot : evt;
    }


    private void reportError(String step, Exception ex, Map<String, Object> evt, Id jobId) {
        Map<String, Object> ctx = new Map<String, Object>();
        ctx.put('queueableId', jobId);
        ctx.put('payload', rawPayload);
        if (evt != null) {
            ctx.put('eventId', evt.containsKey('id') ? evt.get('id') : null);
            ctx.put('eventType', evt.containsKey('type') ? evt.get('type') : null);
        }
        StripeIntegrationError.report(step, ex, ctx, true);
    }
}