public without sharing class StripeIntegrationError {

    private static Set<String> RECIPIENTS = new Set<String>();
    private static EmailNotificationService.IEmailNotificationService mailService = new EmailNotificationService.EmailNotificationServiceImpl();

    static {
        setRecipients('incidencias@campmanyabogados.com');
    }

    public static void setRecipients(String recipientsCsv) {
        RECIPIENTS.clear();
        if (String.isBlank(recipientsCsv)) return;
        for (String r : recipientsCsv.split('[;,]')) {
            String t = (r == null) ? null : r.trim();
            if (!String.isBlank(t)) RECIPIENTS.add(t);
        }
    }

    
    public static void addRecipient(String email) {
        if (!String.isBlank(email)) RECIPIENTS.add(email.trim());
    }

    public static void report(String step, Exception e, Map<String,Object> ctx, Boolean sendEmail) {
        if (ctx == null) ctx = new Map<String,Object>();
        enrich(ctx, e);

        try {
            IntegrationRevisoLogger.logIntegrationStep(
                step,
                new IntegrationResponse(false, safeMsg(e), 'STRIPE_ERROR'),
                ctx
            );
        } catch (Exception logEx) {
            System.debug(LoggingLevel.ERROR, 'IntegrationRevisoLogger falló: ' + logEx.getMessage());
        }

        if (sendEmail == true) {
            try {
                send(step, e, ctx);
            } catch (Exception mailEx) {
                System.debug(LoggingLevel.ERROR, 'Envío email falló: ' + mailEx.getMessage());
            }
        }
    }

    public static void report(String step, String message, Map<String,Object> ctx, Boolean sendEmail) {
        report(step, new AuraHandledException(message), ctx, sendEmail);
    }

    private static void send(String step, Exception e, Map<String,Object> ctx) {
        if (RECIPIENTS == null || RECIPIENTS.isEmpty()) return;
    
        String subject = '[Stripe] ' + step + ' – ' + safeMsg(e);
        String body =
            'Paso: ' + step + '\n' +
            'Org: ' + UserInfo.getOrganizationName() + ' (' + UserInfo.getOrganizationId() + ')\n' +
            'Usuario: ' + UserInfo.getUserName() + ' (' + UserInfo.getUserId() + ')\n' +
            'Fecha: ' + String.valueOf(Datetime.now()) + '\n\n' +
            'Mensaje: ' + safeMsg(e) + '\n' +
            'Tipo: ' + e.getTypeName() + '\n' +
            'Línea: ' + String.valueOf(e.getLineNumber()) + '\n\n' +
            'Contexto:\n' + pretty(ctx) + '\n\n' +
            'Stacktrace:\n' + e.getStackTraceString();
    
        List<String> toList = new List<String>(RECIPIENTS);
        String[] to = new String[toList.size()];
        for (Integer i = 0; i < toList.size(); i++) to[i] = toList[i];
    
        mailService.sendEmail(to, subject, body);
    }

    private static void enrich(Map<String,Object> ctx, Exception e) {
        if (!ctx.containsKey('exceptionType')) ctx.put('exceptionType', e.getTypeName());
        if (!ctx.containsKey('errorMessage'))  ctx.put('errorMessage', safeMsg(e));
        if (!ctx.containsKey('stackTrace'))    ctx.put('stackTrace', e.getStackTraceString());
        if (!ctx.containsKey('lineNumber'))    ctx.put('lineNumber', e.getLineNumber());
    }
    private static String safeMsg(Exception e) {
        String m = (e == null) ? null : e.getMessage();
        return String.isBlank(m) ? '(sin mensaje)' : m;
    }
    private static String pretty(Map<String,Object> ctx) {
        try {
            String json = JSON.serialize(ctx);
            return (json != null && json.length() > 30000)
                ? json.substring(0, 30000) + '…(truncated)'
                : json;
        } catch (Exception ex) {
            return String.valueOf(ctx);
        }
    }
}