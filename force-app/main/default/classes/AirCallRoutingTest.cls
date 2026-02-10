@isTest
public class AirCallRoutingTest {
    
    
     static testMethod void transfarCallTest(){
        AirCallRouting objAirCallRouting = new AirCallRouting();
         objAirCallRouting.transferCall(337997684, '+34 932 71 27 15');
    }
    /*static testMethod void transfarCallsTest(){
        AirCallRouting objAirCallRouting = new AirCallRouting();
        objAirCallRouting.transferCall(337997684, 490328);
    }*/
}