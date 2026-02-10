public class CuttlyServiceInv {
  @InvocableMethod(label='Short Url' description='Shorten Long Url')
   public static List<String> getShortUrls(List<string> urls) {
     List<string> responseUrls=new List<string>();
      if(!urls.isEmpty())
     {
         string url=new CuttlyService().shortUrl(urls[0]);
         responseUrls.add(url);
     }
     return responseUrls;
   }
 }