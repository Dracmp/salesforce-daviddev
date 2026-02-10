public class CuttlyResponseWrapper {
    public Response url;
    public class Response
    {
        public integer status{get;set;}
        public string fullLink{get;set;}
        public string shortLink{get;set;}
        public string title{get;set;}
        public string processDate{get;set;}
    }
    public static CuttlyResponseWrapper parse(string json)
    {
        string jsonString=json.replace('date', 'processDate');
        return (CuttlyResponseWrapper) system.JSON.deserialize(jsonString,CuttlyResponseWrapper.class);
    }
}