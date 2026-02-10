public without sharing class UtilsDiseaseDetailController {
    
    private static DiseaseDetailService.IDiseaseDetailService diseaseDetailService = new DiseaseDetailService.DiseaseDetailServiceImpl();

    @AuraEnabled
    public static Map<String, Object> getDiseases(String param){
        Map<String, Object> resultMap = new Map<String, Object>();
        resultMap = diseaseDetailService.getDiseasesForCIP(param);        
        return resultMap;
    }

    @AuraEnabled
    public static List<Disease__c> getPicklistSpecialityValues(){       
        DiseaseSelector diseaseSelector = new DiseaseSelector();
 
        Set<String> picklistValues = new Set<String>();
        Schema.DescribeFieldResult fieldResult = Disease__C.Speciality__c.getDescribe();
        List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();
        for (Schema.PicklistEntry entry : picklistEntries) {
            picklistValues.add(entry.getValue());
        }
        return diseaseSelector.selectBySpeciality(picklistValues);
    }   
}