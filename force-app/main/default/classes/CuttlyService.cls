public class CuttlyService {
    
    private string call(string param)
    {
        Cuttly__mdt mdt=MetadataReader.getAPIConfig('Cuttly');
        string url='callout:CuttlyURLShortner?key='+mdt.Password__c+'&'+param;
        
        HttpRequest req = new HttpRequest();
        req.setEndpoint(url);
        req.setMethod('GET');
        
        Http http = new Http();
        HTTPResponse res = http.send(req);
        return res.getBody();
    }
    public string shortUrl(string longUrl)
    {  
        return shortUrl(longUrl,'');
    }
    public string shortUrl(string longUrl,string customUrl)
    {
        string url='short='+longUrl+'';
        if(string.isNotBlank(customUrl))
        {
            url=url+'&name='+customUrl+'';
        }
        string responseBody=call(url);
        system.debug('responseBody:'+responseBody);
        if(string.isNotBlank(responseBody))
        {
            //Deserialize string to class
            CuttlyResponseWrapper urlRespnse=CuttlyResponseWrapper.parse(responseBody);
            if(urlRespnse!=null)
            {
                return urlRespnse.url.shortLink;
            }
        }
        return '';
    }
}