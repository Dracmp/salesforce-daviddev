public with sharing class IntegrationRevisoLogger {
    private static final String LOG_OBJECT = 'Integration_Log__c';
    private static final String SOURCE     = 'Reviso Integration';
    private static final Integer MAX_TEXT_LENGTH = 32768;
    private static List<LogEntry> pendingLogs = new List<LogEntry>();
    
    public enum LogLevel { INFO, WARNING, ERROR }
    

    public static void logInfo(String msg) {
        logInfo(msg, null);
    }
    public static void logInfo(String msg, Map<String,Object> ctx) {
        add(LogLevel.INFO, msg, null, null, ctx);
        System.debug(LoggingLevel.INFO,  '[INFO] '  + msg);
    }
    
    public static void logWarning(String msg) {
        logWarning(msg, null);
    }
    public static void logWarning(String msg, Map<String,Object> ctx) {
        add(LogLevel.WARNING, msg, null, null, ctx);
        System.debug(LoggingLevel.WARN,  '[WARN] '  + msg);
    }
    
    public static void logError(String msg) {
        logError(msg, null, null);
    }
    public static void logError(String msg, Exception e) {
        logError(msg, e, null);
    }
    public static void logError(String msg, Exception e, Map<String,Object> ctx) {
        add(LogLevel.ERROR, msg, e, null, ctx);
        flushErrorLogs();
        System.debug(LoggingLevel.ERROR, '[ERROR] ' + msg);
    }
    
    public static void logIntegrationStep(
        String operation,
    IntegrationResponse resp,
    Map<String,Object> ctx
    ) {
        String msg = operation + ' → ' + (resp.success ? 'OK' : 'ERROR')
            + ': ' + resp.message;
        if (resp.success) {
            logInfo(msg, ctx);
        } else {
            logError(msg, null, ctx);
        }
    }
    
    private class LogEntry {
        public LogLevel level;
        public String message;
        public Exception exceptionObj;
        public String category;
        public Map<String, Object> additionalInfo;
        public DateTime logTime;
        
        public LogEntry(
            LogLevel level,
        String message,
        Exception e,
        String category,
        Map<String, Object> additionalInfo
        ) {
            this.level = level;
            this.message = message;
            this.exceptionObj = e;
            this.category = category;
            this.additionalInfo = additionalInfo != null
                ? new Map<String,Object>(additionalInfo)
                : new Map<String,Object>();
            this.logTime = System.now();
        }
        
        public SObject toSObject() {
            SObject s = Schema.getGlobalDescribe()
                .get(LOG_OBJECT).newSObject();
            s.put('Source__c', SOURCE);
            String picklistValue;
            switch on level {
                when INFO    { picklistValue = 'INFO'; }
                when WARNING { picklistValue = 'WARN'; }
                when ERROR   { picklistValue = 'ERR'; }
            }
            s.put('Log_Level__c', picklistValue);
            
            s.put('Message__c', truncate(message));
            s.put('Log_Time__c', logTime);
            
            if (additionalInfo.containsKey('paymentId')) {
                s.put('Related_Record_Id__c', String.valueOf(additionalInfo.get('paymentId')));
                s.put('Related_Object__c', 'Payment__c');
            }
            if (additionalInfo.containsKey('operation')) {
                s.put('Operation__c', String.valueOf(additionalInfo.get('operation')));
            }
            s.put('Context_JSON__c', truncate(JSON.serialize(additionalInfo)));
            
            if (exceptionObj != null) {
                s.put('Exception_Type__c', exceptionObj.getTypeName());
                s.put('Stack_Trace__c', truncate(exceptionObj.getStackTraceString()));
            }
            return s;
        }
        
        private String truncate(String txt) {
            if (txt == null) return null;
            return txt.length() > MAX_TEXT_LENGTH ? txt.left(MAX_TEXT_LENGTH) : txt;
        }
    }
    
    private static void add(
        LogLevel lvl,
    String msg,
    Exception e,
    String cat,
    Map<String,Object> ctx
    ) {
        pendingLogs.add(new LogEntry(lvl, msg, e, cat, ctx));
    }
    
    private static void flushErrorLogs() {
        List<SObject> toInsert = new List<SObject>();
        List<LogEntry> keep = new List<LogEntry>();
        for (LogEntry le : pendingLogs) {
            if (le.level == LogLevel.ERROR) toInsert.add(le.toSObject());
            else keep.add(le);
        }
        pendingLogs = keep;
        if (!toInsert.isEmpty()) insertLogs(toInsert);
    }
    
    public static void flushAllLogs() {
        if (pendingLogs.isEmpty()) return;
        List<SObject> all = new List<SObject>();
        for (LogEntry le : pendingLogs) all.add(le.toSObject());
        pendingLogs.clear();
        insertLogs(all);
    }
    
    @future
    private static void insertLogsAsync(List<String> logsJson) {
        try {
            List<Integration_Log__c> records = new List<Integration_Log__c>();
            for (String jsonRec : logsJson) {
                // Salesforce permite deserializar directamente a SObject
                Integration_Log__c rec = (Integration_Log__c) JSON.deserialize(jsonRec, Integration_Log__c.class);
                records.add(rec);
            }
            insert records;
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'insertLogsAsync failed: ' + e.getMessage());
        }
    }
    
    private static void insertLogs(List<SObject> logsToInsert) {
        List<String> batch = new List<String>();
        for (SObject so : logsToInsert) {
            batch.add(JSON.serialize(so));
        }
        insertLogsAsync(batch);
    }
}