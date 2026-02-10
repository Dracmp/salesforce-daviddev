public with sharing class Consultation131Controller {

    private static CaseService2.ICaseService2 caseService = new CaseService2.CaseService2Impl();
    private static KnowledgeService.IKnowledgeService knowledgeService = new KnowledgeService.KnowledgeServiceImpl(new KnowledgeSelector());


    public class Consultation131DTO {
      @AuraEnabled public Id accountId {get;set;}
      @AuraEnabled public String consulta {get;set;}
      @AuraEnabled public String solucion1 {get;set;}
      @AuraEnabled public String solucion2 {get;set;}
      @AuraEnabled public String solucion3 {get;set;}
      @AuraEnabled public String posibleSolucion {get;set;}
  } 

  @AuraEnabled
  public static Map<String, Boolean> getPermissionSets(List<String> permissionSetNames) {
      Map<String, Boolean> permissionSetMap = new Map<String, Boolean>();
  
      for (String permissionSetName : permissionSetNames) {
          List<PermissionSetAssignment> psaList = [
              SELECT AssigneeId 
              FROM PermissionSetAssignment 
              WHERE PermissionSet.Name = :permissionSetName 
              AND AssigneeId = :UserInfo.getUserId()
          ];
          permissionSetMap.put(permissionSetName, !psaList.isEmpty());
      }
      return permissionSetMap;
  }
  
    @AuraEnabled
    public static List<String> getPicklistValues() {
      List<String> picklistValues = new List<String>();
      Schema.DescribeFieldResult fieldResult = Case.Possible_Correct_Option__c.getDescribe();
      List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();
      for (Schema.PicklistEntry entry : picklistEntries) {
        picklistValues.add(entry.getValue());
      }
      return picklistValues;
    }
  
    @AuraEnabled
    public static Map<String, Object> createCase(Consultation131DTO consultation131DTO, Id currentUser) {
        Map<String, Object> response = new Map<String, Object>();
        
        Case case131 = new Case();
        case131.RecordTypeId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Consulta_131' AND SObjectType = 'Case' LIMIT 1].Id;
        case131.Subject = 'Consulta 1-3-1 - '+System.today().format()+' - '+ UserInfo.getName();
        case131.Consultation__c = consultation131DTO.consulta;
        case131.First_Solution__c = consultation131DTO.solucion1;
        case131.Second_Solution__c = consultation131DTO.solucion2;
        case131.Third_Solution__c = consultation131DTO.solucion3;
        case131.Possible_Correct_Option__c = consultation131DTO.posibleSolucion;
        case131.AccountId = consultation131DTO.accountId;
        
        response = caseService.createConsultation131Case(case131, currentUser);

        return response;
    }


    @AuraEnabled
    public static Map<String, Object> updateCaseSolution(Id caseId, String solucionCorrecta, String solucionPicklistOptionCorrecta, Integer rating) {
        Map<String, Object> response = new Map<String, Object>();
        response = caseService.updateConsultation131Case(caseId, solucionCorrecta, solucionPicklistOptionCorrecta, rating);
        return response;
    }

    @AuraEnabled
    public static Map<String, Object> updateCaseResponsible(Id caseId, Id newResponsibleId) {
      Map<String, Object> response = new Map<String, Object>();
      response = caseService.updateResponsibleConsultation131Case(caseId, newResponsibleId);
      return response;
    }

    @AuraEnabled
    public static Map<String, Object> closeConsultation(Id caseId, Integer rating, String caseComment) {
      Map<String, Object> response = new Map<String, Object>();
      response = caseService.closeConsultation131Case(caseId, rating, caseComment);
      return response;
    }

    @AuraEnabled
    public static Map<String, Object> closeNullConsultation(Id caseId, String nullSolution) {
      Map<String, Object> response = new Map<String, Object>();
      response = caseService.closeConsultation131Case(caseId, null, nullSolution);
      return response;
    }

    @AuraEnabled
    public static Map<String, Object> createKnowledgeArticle(String title, String consulta, String solucion) {
      Map<String, Object> response = new Map<String, Object>();
      response = knowledgeService.createArticleByTitle(title, consulta, solucion);
      return response;
    }

}