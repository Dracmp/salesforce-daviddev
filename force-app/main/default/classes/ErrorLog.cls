/**
 * @description       : 
 * @author            : anton.solomin@blackbirdcrew.com
 * @group             : 
 * @last modified on  : 07-09-2021
 * @last modified by  : enric.mora@blackbirdcrew.com 
 * Modifications Log 
 * Ver   Date         Author                            Modification
 * 1.0   15-07-2021   anton.solomin@blackbirdcrew.com   Initial Version
 * 1.0   07-09-2021   enric.mora@blackbirdcrew.com      Added stack piles to avoid reaching commit statement limits
**/
public class ErrorLog {

    private static List<Error_log__c> errorLogs = new List<Error_log__c>();

    public static void addErrorLog(string errorMessage,string statusCode,string className,string methodName) {
        try {
            insert buildErrorLog(errorMessage, statusCode, className, methodName);
        } catch (Exception e) { }
    }

    private static Error_log__c buildErrorLog(String message, String statusCode, String className, String methodName) {
        return new Error_log__c(
            Error_message__c = message,
            Method_name__c = methodName,
            Status_code__c = statusCode,
            Class_Name__c = className
        );
    }

    public static void stackErrorLog(String message, String statusCode, String className, String methodName) {
        errorLogs.add(buildErrorLog(message, statusCode, className, methodName));
    }

    public static void saveStackedLogs() {
        Database.insert(errorLogs, false);
    }
}