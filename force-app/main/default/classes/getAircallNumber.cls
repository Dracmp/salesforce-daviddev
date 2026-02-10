public class getAircallNumber {
    //Test class :: getAircallNumberTest
    public void accountGet(string phoneNumber,integer id){
        try{
             AirCallRouting objAircallRouting = new AirCallRouting();
         system.debug('Phone:: ' + phoneNumber + ' :: call id:: ' + id);
           phoneNumber = phoneNumber.replace('-', ' ');
           phoneNumber = phoneNUmber.deleteWhitespace();
        //Get Account list based on Incoming Aircall phone number.
        List<Account> lstAccount = [Select Id,Phone,LifecycleStageHubspot__pc FROM Account where phone =: phoneNumber AND LifecycleStageHubspot__pc = 'Customer'];
        if(lstAccount.size() > 0){
            //Transfer to call Group A
            //objAircallRouting.getNumber(217342,id);171137
            //objAircallRouting.getNumber(171137,id);
            objAircallRouting.transferCall(id, '+34 932 71 27 15');
        }
        else{
            //Transfer to call Group B
             objAircallRouting.transferCall(id, '+34 932 20 12 99');
            //objAircallRouting.getNumber(217825,id);
            //objAircallRouting.getNumber(171139,id);
        }
        }
        catch(Exception ee){
        }
    }
}