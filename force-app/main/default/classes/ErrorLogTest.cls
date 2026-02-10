@isTest
public class ErrorLogTest {

    static testMethod void addErrorLogTest(){
        ErrorLog.addErrorLog('Null pointer exception', '204','test', 'test');
        ErrorLog.stackErrorLog('a', 'a', 'a', 'a');
        ErrorLog.saveStackedLogs();
    }
}