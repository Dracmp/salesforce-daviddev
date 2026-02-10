public without sharing class CipCausaEnfermedadController {
    private static DiseaseDetailService.IDiseaseDetailService diseaseDetailService = new DiseaseDetailService.DiseaseDetailServiceImpl();

    @AuraEnabled
    public static Map<String, Object> getDiseases(String param){
        Map<String, Object> resultMap = new Map<String, Object>();
        try {
            resultMap = diseaseDetailService.getDiseasesForCIP(param);
            return  resultMap;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<String> getPicklistSpecialityValues(){
        
        List<String> picklistValues = new List<String>();
        try {
            Schema.DescribeFieldResult fieldResult = Disease__C.Speciality__c.getDescribe();
            List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();
            for (Schema.PicklistEntry entry : picklistEntries) {
              picklistValues.add(entry.getValue());
            }
            
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return picklistValues;
    }

    @AuraEnabled
    public static Map<String, Object> createDisease (Id mainDiseaseId, Id interviewId, List<Map<Object, Object>> secondaryDiseasesMap, List<Map<String, Object>> inputDiseaseNotFoundMap, String contingencia ){
        
        Map<String, Object> resultMap = new Map<String, Object>();
        try {
            if(inputDiseaseNotFoundMap != null && !inputDiseaseNotFoundMap.isEmpty() && inputDiseaseNotFoundMap.get(0).get('type') == 'primary') {
                resultMap = diseaseDetailService.createMainDiseaseNotFound(inputDiseaseNotFoundMap.get(0), interviewId, contingencia);
            } else {
                resultMap = diseaseDetailService.createMainDisease(mainDiseaseId, interviewId, contingencia);
                resultMap = diseaseDetailService.createSecondaryDiseases (secondaryDiseasesMap,inputDiseaseNotFoundMap, interviewId, contingencia);
            }
     
        } catch (Exception e) {
            throw new AuraHandledException('Error in createDisease: ' + e.getMessage());
        }

        return resultMap;
    }
}