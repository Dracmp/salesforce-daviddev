public class AircallCreateCall {
	public String token{get;set;}
		public Integer timestamp{get;set;}
		public String resource{get;set;}
		public data data{get;set;}
		public String event{get;set;}
	public class user{
		public Boolean available{get;set;}
		public String email{get;set;}
		public String availability_status{get;set;}
		public String name{get;set;}
		public String created_at{get;set;}
		public String direct_link{get;set;}
		public String time_zone{get;set;}
		public Integer id{get;set;}
	}
	public class tags{
		public String name{get;set;}
		public Integer created_at{get;set;}
		public tagged_by tagged_by{get;set;}
		public Integer id{get;set;}
	}
	public class tagged_by{
		public String email{get;set;}
		public Boolean available{get;set;}
		public String name{get;set;}
		public String availability_status{get;set;}
		public String direct_link{get;set;}
		public String created_at{get;set;}
		public Integer id{get;set;}
	}
	public class posted_by{
		public String availability_status{get;set;}
		public String email{get;set;}
		public String name{get;set;}
		public Boolean available{get;set;}
		public String direct_link{get;set;}
		public String created_at{get;set;}
		public Integer id{get;set;}
	}
	public class numbers{
		public String created_at{get;set;}
		public String country{get;set;}
		public String digits{get;set;}
		public String time_zone{get;set;}
		public String name{get;set;}
		public Boolean open{get;set;}
		public String direct_link{get;set;}
		public String availability_status{get;set;}
		public Integer id{get;set;}
		public Boolean is_ivr{get;set;}
		public messages messages{get;set;}
		public Boolean live_recording_activated{get;set;}
	}
	public class data{
		public String transferred_to{get;set;}
		public user user{get;set;}
		public String raw_digits{get;set;}
		//public String contact{get;set;}
		public String asset{get;set;}
		public Boolean archived{get;set;}
		public String recording{get;set;}
		public String assigned_to{get;set;}
		public String voicemail{get;set;}
		public String cost{get;set;}
		public Integer duration{get;set;}
		public numbers numbers{get;set;}
		public Integer ended_at{get;set;}
		public Integer started_at{get;set;}
		public String missed_call_reason{get;set;}
		public Integer answered_at{get;set;}
		public String status{get;set;}
		public list<comments> comments{get;set;}
		public String direction{get;set;}
		public list<tags> tags{get;set;}
		public String direct_link{get;set;}
		public list<String> teams{get;set;}
		public Integer id{get;set;}
	}
	public class comments{
		public Integer id{get;set;}
		public Integer posted_at{get;set;}
		public posted_by posted_by{get;set;}
		public String content{get;set;}
	}
    public class messages{
		public String ivr{get;set;}
		public String voicemail{get;set;}
		public String closed{get;set;}
		public String waiting{get;set;}
		public String callback_later{get;set;}
		public String welcome{get;set;}
		public String unanswered_call{get;set;}
		public String ringing_tone{get;set;}
		public String after_hours{get;set;}
	}
    public static AircallCreateCall parse(String json){
        try{
            return (AircallCreateCall) System.JSON.deserialize(json, AircallCreateCall.class);
        }
        catch(Exception ee){
            system.debug(ee.getMessage());
            testObj__c obj = new testObj__c();
            obj.Name = 'Error call: ';
            obj.body__c = ee.getMessage();
           	insert obj;
            return null;
        }		
	}
}