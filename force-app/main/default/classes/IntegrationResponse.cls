public class IntegrationResponse {
    
    @AuraEnabled public Boolean success;
    @AuraEnabled public String  message;
    @AuraEnabled public String  errorCode;
    
    
    public IntegrationResponse() {}
    
    public IntegrationResponse(Boolean success, String  message, String  errorCode) {
        this.success   = success;
        this.message   = message;
        this.errorCode = errorCode;
    }
    
    public static IntegrationResponse ok(String msg) {
        return new IntegrationResponse(true,  msg, null);
    }
    public static IntegrationResponse fail(String code, String msg) {
        return new IntegrationResponse(false, msg, code);
    }
        
    public Boolean isOk()    { return success; }
    public Boolean isError() { return !success; }
    
    override
    public String toString() {
        return JSON.serialize(this);
    }
}