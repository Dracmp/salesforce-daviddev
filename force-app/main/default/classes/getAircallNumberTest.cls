@isTest
public class getAircallNumberTest {
   static testMethod void accountGetTest(){
        getAircallNumber objAccount = new getAircallNumber();
		objAccount.accountGet('+917433891391', 3388774);
       
    }
    static testMethod void accountGetAccountTest(){
         getAircallNumber objAccount = new getAircallNumber();
		objAccount.accountGet('+34934195431', 3388774);
        AirCallRoutingTest obj = new AirCallRoutingTest();
    }
}