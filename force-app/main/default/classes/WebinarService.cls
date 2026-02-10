public without sharing class WebinarService {
    @AuraEnabled(cacheable=true)
    public static String staticResourceSearch() {

        List<StaticResource> resources = new List<StaticResource>([
            SELECT Id, Name, Body
            FROM StaticResource
            WHERE Name = 'NextWebinarBody'
        ]);

        if (resources.isEmpty()) {
            return null;
        }

        return resources[0].Body.toString();
    }
}