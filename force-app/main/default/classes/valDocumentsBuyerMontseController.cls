public without sharing class valDocumentsBuyerMontseController {
    
    @AuraEnabled
    public static void updateValoracionStage(Id recordId){
        ValStartDocumentsHelper.updateValorationField(recordId, ValStartDocumentsHelper.VALORACION_BLOCK0_STAGE, 'text', 'Stage__c');
    }

    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock1AttachmentsVisibility(Id recordId) {
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = new List<ValStartDocumentsHelper.AttachmentFile>();
        ValStartDocumentsHelper.getBlock1MontseAttachments(wrapper, recordId);
        return wrapper;
    }

    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock2Attachments(Id recordId, Boolean hasDisability, Boolean hasDependency, Boolean hasLifeInsurance, Boolean workedAfterPension){
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = new List<ValStartDocumentsHelper.AttachmentFile>();
        wrapper = ValStartDocumentsHelper.getBlock2PabloAttachments(wrapper, recordId, hasDependency, hasDisability, hasLifeInsurance, workedAfterPension);
        return wrapper;
    }

    @AuraEnabled
    public static INSSResolution__c getINSSResolutionByValoration(Id recordId){
        List<INSSResolution__c> lstINSS = ValStartDocumentsHelper.getINSSResolutionByValoration(recordId);
        if(!lstINSS.isEmpty()) {
            return lstINSS[0];
        } else {
            return null;
        }
    }    

    @AuraEnabled
    public static void updatePensionFields(Id recordId, Boolean value){
        Id inssId = [SELECT Id FROM INSSResolution__c WHERE Valoration__c = :recordId ORDER BY CreatedDate DESC LIMIT 1].Id;
        ValStartDocumentsHelper.updateINSSResolutionPensionFields(inssId, value);
    }

    @AuraEnabled
    public static Valoracion__c isIncreasePensionSent(Id valId) {
        List<Valoracion__c> lstVals = [SELECT IncreasePensionSent__c, HasDependency__c, HasDisability__c, HasLifeInsurance__c FROM Valoracion__c WHERE Id = :valId];
        return lstVals[0];
    }

    // This method gets returns a wrapper with the screen that should load in the -ValStartDocuments- LWC
    @AuraEnabled
    public static ValStartDocumentsHelper.AvailableBlocksWrapper getDefaultScreen(Id valoracionId){

        ValStartDocumentsHelper.AvailableBlocksWrapper result = new ValStartDocumentsHelper.AvailableBlocksWrapper();
        result = ValStartDocumentsHelper.getValoracionScreen(valoracionId, result);
        return result;
    }

    @AuraEnabled
    public static void updateIncreasePensionFields(Id valId, Boolean hasDisabilityChecked, Boolean hasDependencyChecked, Boolean hasLifeInsurance){
        ValStartDocumentsHelper.updateIncreasePensionFields(valId, hasDisabilityChecked, hasDependencyChecked, hasLifeInsurance);
    }

    @AuraEnabled
    public static Boolean diseaseQuestionsAnswered(Id recordId){
        List<DiseaseDetail__c> lstDiseases = [SELECT Id, QuestionsAnswered__c FROM DiseaseDetail__c WHERE Valoracion__c = :recordId];
        
        if(!lstDiseases.isEmpty()) {
            for(DiseaseDetail__c disease : lstDiseases) {
                if(!disease.QuestionsAnswered__c) {
                    return false;
                }
            }
            return true;
            
        } else {
            return false;
        }
    }

    @AuraEnabled
    public static Map<String, Object> documentTypification(Id recordId){
        Map<String, Object> result = new Map<String, Object>();

        List<DocumentTypification__c> documents = [SELECT Id, Status__c FROM DocumentTypification__c WHERE Type__c = 'Informe médico' AND Valoracion__c = :recordId];
        
        if(!documents.isEmpty()) {
            result.put('exist', true);
            result.put('status', true);
            for(DocumentTypification__c document : documents) {
                if(document.Status__c != 'Validado'){
                    result.put('status', false);
                }
            }    
        } else {
            result.put('exist', false);
            return result;
        }

        return result;

    }
    
    @AuraEnabled
    public static List<DiseaseDetail__c> getValorationDiseases(String valId) {
        return ValStartDocumentsHelper.getValorationDiseases(valId);
    }

    @AuraEnabled
    public static Valoracion__c getValorationResult(Id recordId) {

        Valoracion__c val = [SELECT Id, ExpectedGrade__c, ExpectedPension__c, NegativeValorationReason__c, NextSteps__c, ResultsMessage__c, ResultsExplanation__c, ResultsNextSteps__c, ResultsBenefits__c, BuyerPersona__c 
            FROM Valoracion__c WHERE Id = :recordId];

        return val;
    }

    @AuraEnabled
    public static List<ValStartDocumentsHelper.AttachmentFile> getBlock0AttachmentsVisibility(Id recordId, Boolean notificationDateRequested, Boolean medicalTribunalDateRequested) {
        List<ValStartDocumentsHelper.AttachmentFile> wrapper = new List<ValStartDocumentsHelper.AttachmentFile>();
        ValStartDocumentsHelper.getBlock0CarolinaAttachments(wrapper, recordId, notificationDateRequested, medicalTribunalDateRequested);
        return wrapper;
    }

    @AuraEnabled
    public static INSSResolution__c getMedicalTribunalDate  (Id recordId){
        List<INSSResolution__c> lstResolution = [SELECT Id, MedicalCommittee__c, MedicalCommitteeSent__c FROM INSSResolution__c WHERE Valoration__c = :recordId LIMIT 1];
        if(lstResolution.isEmpty()) {
            List<Valoracion__c> val = [SELECT Id, Name FROM Valoracion__c WHERE Id = :recordId];
            lstResolution.add(new INSSResolution__c(
                    Name = (val[0].Name),
                    MedicalCommitteeSent__c = false,
                    Valoration__c = recordId
                ));
            insert lstResolution;
        }
        return lstResolution[0];
    }

    @AuraEnabled
    public static Valoracion__c getNotificationDate(Id recordId){
        List<Valoracion__c> lstVals = [SELECT NotificationDate__c, NotificationDateSent__c, Opportunity__r.Account.ComunidadAutonoma__pc FROM Valoracion__c WHERE Id = :recordId LIMIT 1];
        lstVals[0].NotificationDate__c = WorkingDaysService.addWorkingDays(lstVals[0].Opportunity__r.Account.ComunidadAutonoma__pc, lstVals[0].NotificationDate__c, 30);
        return lstVals[0];
    }

}