public without sharing class ValStartDocumentsHelper {

    // Constants for Valoracion sObject BuyerPersona__c
    public static final String ANTONIO_BUYER_PERSONA = 'persona_1';
    public static final String CAROLINA_BUYER_PERSONA = 'persona_8';
    public static final String MAURICIO_BUYER_PERSONA = 'persona_11';
    public static final String MONTSE_BUYER_PERSONA = 'persona_9';
    public static final String PABLO_BUYER_PERSONA = 'persona_3';
    public static final String MANUEL_BUYER_PERSONA = 'persona_4';
    public static final String MARTA_BUYER_PERSONA = 'persona_5';
    public static final String MIGUEL_BUYER_PERSONA = 'persona_6';
    public static final String ALFREDO_BUYER_PERSONA = 'persona_16';
    public static final String ENCARNA_BUYER_PERSONA = 'persona_2';

    // Constants for Account sObject Regimen_SS__c
    private static final String GENERAL_REGIME_ACCOUNT_REGIME_SS = 'Régimen General';
    private static final String RETA_ACCOUNT_REGIME_SS = 'RETA';
    private static final String HOME_WORKERS_ACCOUNT_REGIME_SS = 'Trabajadores del Hogar';
    private static final String SEA_REGIME_ACCOUNT_REGIME_SS = 'Régimen del Mar';
    private static final String PASIVE_CLASSES_ACCOUNT_REGIME_SS = 'Funcionario - Clases Pasivas';

    // Constants for Document Typification sObject types
    private static final String DNI_DOCUMENT_TYPIFICATION = 'DNI';
    private static final String LABORAL_LIVE_DOCUMENT_TYPIFICATION = 'Vida Laboral';
    private static final String CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION = 'Bases de Cotización';
    private static final String PROVIDED_SERVICES_DOCUMENT_TYPIFICATION = 'Certificado Servicios Prestados';
    private static final String LEAVE_REPORT_DOCUMENT_TYPIFICATION = 'Parte Baja';
    private static final String UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION = 'Resolución Paro';
    private static final String IAE_CERTIFCATE_DOCUMENT_TYPIFICATION = 'Certificado IAE';
    private static final String EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION = 'Contrato de trabajo';
    private static final String NOMINATION_DOCUMENT_TYPIFICATION = 'Nombramiento';
    private static final String DISABILITY_RESOLUTION_DOCUMENT_TYPIFICATION = 'Resolución discapacidad';
    private static final String DEPENDENCY_RESOLUTION_DOCUMENT_TYPIFICATION = 'Resolución dependencia';
    private static final String INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION = 'Resolución inicial INSS IP';
    private static final String INSS_RESOLUTION_DOCUMENT_TYPIFICATION = 'Resolución INSS';
    private static final String ICAMS_DOCUMENT_TYPIFICATION = 'Informe síntesis / Dictamen ICAMS (CAT)';
    private static final String BENEFIT_SURCHARGE_DOCUMENT_TYPIFICATION = 'Recargo de prestaciones';
    private static final String CIVIL_LIABILITY_INDEMNIFICATION_DOCUMENT_TYPIFICATION = 'Indemnización por responsabilidad civil';
    private static final String VL_DOCUMENTS_DOCUMENT_TYPIFICATION = 'Documentos VL';
    private static final String BC_DOCUMENTS_DOCUMENT_TYPIFICATION = 'Documentos BC';
    private static final String DISMISSAL_LETTER_DOCUMENT_TYPIFICATION = 'Carta de despido';
    private static final String TERMINATION_DOCUMENT_TYPIFICATION = 'Finiquito';
    private static final String PAYROLLS_DOCUMENT_TYPIFICATION = 'Nómina';
    private static final String INDEMNIFICATION_DOCUMENT_TYPIFICATION = 'Indemnización';
    private static final String PARTICULAR_CONDITIONS_DOCUMENT_TYPIFICATION = 'Condiciones Particulares';
    private static final String GENERAL_CONDITIONS_DOCUMENT_TYPIFICATION = 'Condiciones Generales';
    private static final String HEALTH_QUESTIONNAIRE_DOCUMENT_TYPIFICATION = 'Cuestionario de salud';
    private static final String JUDGMENT_DOCUMENT_TYPIFICATION = 'Sentencia';
    private static final String DEATH_CERTIFICATE_DOCUMENT_TYPIFICATION = 'Certificado de defunción';
    private static final String FAMILY_BOOK_DOCUMENT_TYPIFICATION = 'Libro de familia';
    private static final String LIFE_INSURANCE_DOCUMENT_TYPIFICATION = 'Seguro de vida';

    private static final List<String> MULTIPLE_ATTACHMENTS_DOCUMENT_TYPIFICATIONS = new List<String>{PAYROLLS_DOCUMENT_TYPIFICATION}; 


    // Constants for Document Typification sObject status
    public static final String PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION = 'Pendiente de validar';
    public static final String VALIDATED_STATUS_DOCUMENT_TYPIFICATION = 'Validado';
    public static final String REJECTED_STATUS_DOCUMENT_TYPIFICATION = 'Rechazado';
    
    // Constants for the Valoracion sObject stages
    public static final String VALORACION_BLOCK0_STAGE = 'Bloque 0';
    public static final String VALORACION_PRE0_STAGE = 'PRE0';
    public static final String VALORACION_BLOCK1_STAGE = 'Bloque 1';
    public static final String VALORACION_PRE1_STAGE = 'PRE1';
    public static final String VALORACION_BLOCK2_STAGE = 'Bloque 2';
    public static final String VALORACION_PRE2_STAGE = 'PRE2';
    public static final String VALORACION_BLOCK3_STAGE = 'Bloque 3';
    public static final String VALORACION_PRE3_STAGE = 'PRE3';
    public static final String VALORACION_BLOCK4_STAGE = 'Bloque 4';
    public static final String VALORACION_VALORATION_STAGE = 'Valoración';
    public static final String VALORACION_PROPOSAL_STAGE = 'Propuesta';
    public static final String VALORACION_RESULT_STAGE = 'Resultado';

    // Constants for the Laboral Situation Detail type picklist
    public static final String SICK_LEAVE_LABORAL_SITUATION_TYPE = 'Baja médica';
    public static final String UNEMPLOYED_LABORAL_SITUATION_TYPE = 'Desempleo';

    // Constants for Buyer personas that shows the result before block 4
    public static final List<String> BLOCK2_RESULT_BUYERS = new List<String> {ALFREDO_BUYER_PERSONA, MARTA_BUYER_PERSONA};

    public static Id getAccountValoration() {
        UserInfo.getUserId();
        Id acctId = [SELECT Contact.AccountId FROM User WHERE Id = :UserInfo.getUserId()].Contact.AccountId;
        return [SELECT Id FROM Valoracion__c WHERE Opportunity__r.AccountId = :acctId ORDER BY CreatedDate DESC LIMIT 1].Id;
    }

    public static List<Valoracion__c> getValoracion(Id valoracionId) {
        return [SELECT Id, Stage__c, BuyerPersona__c, Opportunity__r.AccountId, Regimen_SS__c, Opportunity__r.Account.WorkSituation__pc, Opportunity__r.Account.FirstName, Opportunity__r.Account.LastName FROM Valoracion__c WHERE Id = :valoracionId];
    }

    // Method that receives the Valoracion__c record BuyerPersona__c field value and returns the -AvailableBuyerPersonaWrapper- wrapper instance with the buyer the user should go through.
    public static AvailableBuyerPersonaWrapper getBuyerPersona(Id valoracionId, AvailableBuyerPersonaWrapper wrapper) {

        List<Valoracion__c> lstVals = getValoracion(valoracionId);

        if(String.valueOf(lstVals[0].BuyerPersona__c) != null) {
            if(String.valueOf(lstVals[0].BuyerPersona__c).equals(ANTONIO_BUYER_PERSONA)) {
                wrapper.antonio = true;
            } else if(String.valueOf(lstVals[0].BuyerPersona__c).equals(CAROLINA_BUYER_PERSONA)) {
                wrapper.carolina = true;
            } else if(String.valueOf(lstVals[0].BuyerPersona__c).equals(MAURICIO_BUYER_PERSONA)) {
                wrapper.mauricio = true;
            } else if(String.valueOf(lstVals[0].BuyerPersona__c).equals(MONTSE_BUYER_PERSONA)) {
                wrapper.montse = true;
            } else if(String.valueOf(lstVals[0].BuyerPersona__c).equals(PABLO_BUYER_PERSONA)) {
                wrapper.pablo = true;
            } else if(String.valueOf(lstVals[0].BuyerPersona__c).equals(MANUEL_BUYER_PERSONA)) {
                wrapper.manuel = true;
            } else if(String.valueOf(lstVals[0].BuyerPersona__c).equals(MARTA_BUYER_PERSONA)) {
                wrapper.marta = true;
            } else if(String.valueOf(lstVals[0].BuyerPersona__c).equals(MIGUEL_BUYER_PERSONA)) {
                wrapper.miguel = true;
            } else if(String.valueOf(lstVals[0].BuyerPersona__c).equals(ALFREDO_BUYER_PERSONA)) {
                wrapper.alfredo = true;
            } else if(String.valueOf(lstVals[0].BuyerPersona__c).equals(ENCARNA_BUYER_PERSONA)) {
                wrapper.encarna = true;
            }
        } else {
            throw new AuraHandledException('La valoración no tiene asignado ningún buyer persona.');
        }

        return wrapper;
    }

    // Method that receives the Valoracion__c record Stage__c field value and returns the -AvailableBlocksWrapper- wrapper instance with the blocks the user can go through.
    public static AvailableBlocksWrapper getValoracionScreen(Id valoracionId, AvailableBlocksWrapper wrapper) {

        List<Valoracion__c> lstVals = getValoracion(valoracionId);

        if(String.valueOf(lstVals[0].Stage__c).equals(VALORACION_BLOCK0_STAGE)) {
            wrapper.homeScreenVisible = false;
            wrapper.block0ScreenVisible =  true;

        } else if(String.valueOf(lstVals[0].Stage__c).equals(VALORACION_BLOCK1_STAGE) || String.valueOf(lstVals[0].Stage__c).equals(VALORACION_PRE0_STAGE) || 
        (BLOCK2_RESULT_BUYERS.contains(lstVals[0].BuyerPersona__c) && (String.valueOf(lstVals[0].Stage__c).equals(VALORACION_PRE1_STAGE) || String.valueOf(lstVals[0].Stage__c).equals(VALORACION_PRE2_STAGE)))) {
            wrapper.homeScreenVisible = false;
            wrapper.block1ScreenVisible = true;

        } else if (String.valueOf(lstVals[0].Stage__c).equals(VALORACION_BLOCK2_STAGE) || String.valueOf(lstVals[0].Stage__c).equals(VALORACION_PRE1_STAGE) || 
        String.valueOf(lstVals[0].Stage__c).equals(VALORACION_BLOCK3_STAGE) || String.valueOf(lstVals[0].Stage__c).equals(VALORACION_PRE2_STAGE) || 
        String.valueOf(lstVals[0].Stage__c).equals(VALORACION_PRE3_STAGE) || String.valueOf(lstVals[0].Stage__c).equals(VALORACION_PROPOSAL_STAGE) || 
        String.valueOf(lstVals[0].Stage__c).equals(VALORACION_VALORATION_STAGE)) {
            wrapper.homeScreenVisible = false;
            wrapper.block2ScreenVisible = true;
            
        } else if(String.valueOf(lstVals[0].Stage__c).equals(VALORACION_BLOCK4_STAGE) || String.valueOf(lstVals[0].Stage__c).equals(VALORACION_RESULT_STAGE)) {
            wrapper.homeScreenVisible = false;
            wrapper.block4ScreenVisible = true;
        }

        return wrapper;
    }
    
    public static List<INSSResolution__c> getINSSResolutionByValoration(Id recordId) {
        return [SELECT Id, WorkedAfterPension__c, WorkedAfterPensionSent__c FROM INSSResolution__c WHERE Valoration__c = :recordId ORDER BY LastModifiedDate LIMIT 1];
    }


    // Method that receives the -VisibleAttachments- default wrapper and a Valoracion__c sObject record Id. The wrapper is returned indicating which documents are requested
    // and the status of each DocumentTypification__c record related to the Valoracion__c record.
    public static List<AttachmentFile> getBlock0CarolinaAttachments(List<AttachmentFile> wrapper, Id valoracionId, Boolean notificationDateRequested, Boolean medicalTribunalDateRequested) {

        List<Valoracion__c> lstVals = getValoracion(valoracionId);
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        if(!notificationDateRequested) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(!medicalTribunalDateRequested) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, ICAMS_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    // Method that receives the -VisibleAttachments- default wrapper, Valoracion__c sObject record Id and a boolean. The wrapper is returned indicating which documents are requested
    // and the status of each DocumentTypification__c record related to the Valoracion__c record.
    public static List<AttachmentFile> getBlock1Attachments(List<AttachmentFile> wrapper, Id recordId, Boolean otherRegimesChecked) {

        List<Valoracion__c> lstVals = getValoracion(recordId);
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        // Return the -VisibleAttachments- wrapper indicating if the 'DNI' document is new, pending, in valoration or rejected
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, DNI_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        // Save Account record Regimen_SS__c picklist values in a list
        List<String> lstAccountRegimeValues = new List<String>();
        if(!String.isEmpty(lstVals[0].Regimen_SS__c)) {
            lstAccountRegimeValues = String.valueOf(lstVals[0].Regimen_SS__c).split(';');
        }

        // If the Valoracion__c record has "Funcionario - Clases Pasivas" value for the Regimen_SS__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Certificación Servicios Prestados' document is pending, in valoration or rejected    
        if(lstAccountRegimeValues.contains(PASIVE_CLASSES_ACCOUNT_REGIME_SS)) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, PROVIDED_SERVICES_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        // If the Valoracion__c record has "Régimen Genral" / "RETA" / "Trabajadores del Hogar" / "Régimen del Mar" value for the Regimen_SS__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Vida Laboral' and 'Bases de Cotización' documents are pending, in valoration or rejected
        } if((lstAccountRegimeValues.contains(GENERAL_REGIME_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(RETA_ACCOUNT_REGIME_SS) || 
        lstAccountRegimeValues.contains(HOME_WORKERS_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(SEA_REGIME_ACCOUNT_REGIME_SS)) || otherRegimesChecked) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, LABORAL_LIVE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // If the Valoracion__c record related laboral situation details has "Baja médica" value for the Type__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Parte de Baja' document is pending, in valoration or rejected
        List<LaborSituationDetail__c> lstLaboralSituationDetails = [SELECT Id, Type__c FROM LaborSituationDetail__c WHERE Valoracion__c = :recordId AND Active__c = true];
        if(!lstLaboralSituationDetails.isEmpty() && lstLaboralSituationDetails[0].Type__c == SICK_LEAVE_LABORAL_SITUATION_TYPE) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, LEAVE_REPORT_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // If the Valoracion__c record has "Paro" value for the Type__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Resolución Paro' document is pending, in valoration or rejected
        if(!lstLaboralSituationDetails.isEmpty() && lstLaboralSituationDetails[0].Type__c ==  UNEMPLOYED_LABORAL_SITUATION_TYPE) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    public static List<AttachmentFile> getBlock1MauricioAttachments(List<AttachmentFile> wrapper, Id recordId, Boolean otherRegimesChecked) {

        List<Valoracion__c> lstVals = getValoracion(recordId);
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        // Return the -VisibleAttachments- wrapper indicating if the 'DNI' document is new, pending, in valoration or rejected
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, DNI_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        // Save Regimen_SS__c picklist values in a list
        List<String> lstAccountRegimeValues = new List<String>();
        if(!String.valueOf(lstVals[0].Regimen_SS__c).split(';').isEmpty()) {
            lstAccountRegimeValues = String.valueOf(lstVals[0].Regimen_SS__c).split(';');
        }

        // If the Valoracion__c record has "Funcionario - Clases Pasivas" value for the Regimen_SS__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Certificación Servicios Prestados' document is pending, in valoration or rejected    
        if(lstAccountRegimeValues.contains(PASIVE_CLASSES_ACCOUNT_REGIME_SS)) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, PROVIDED_SERVICES_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        // If the Valoracion__c record has "Régimen Genral" / "RETA" / "Trabajadores del Hogar" / "Régimen del Mar" value for the Regimen_SS__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Vida Laboral' and 'Bases de Cotización' documents are pending, in valoration or rejected
        } if((lstAccountRegimeValues.contains(GENERAL_REGIME_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(RETA_ACCOUNT_REGIME_SS) || 
        lstAccountRegimeValues.contains(HOME_WORKERS_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(SEA_REGIME_ACCOUNT_REGIME_SS)) || otherRegimesChecked) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, LABORAL_LIVE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }
        
        // If the Valoracion__c record related laboral situation details has "Baja médica" value for the Type__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Parte de Baja' document is pending, in valoration or rejected
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, LEAVE_REPORT_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        // If the Valoracion__c record has "Paro" value for the Type__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Resolución Paro' document is pending, in valoration or rejected
        List<LaborSituationDetail__c> lstLaboralSituationDetails = [SELECT Id, Type__c FROM LaborSituationDetail__c WHERE Valoracion__c = :recordId AND Active__c = true];
        if(!lstLaboralSituationDetails.isEmpty() && lstLaboralSituationDetails[0].Type__c ==  UNEMPLOYED_LABORAL_SITUATION_TYPE) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        wrapper.addAll(getDocumentTypification(lstVals[0].Id, PAYROLLS_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    public static List<AttachmentFile> getBlock1MontseAttachments(List<AttachmentFile> wrapper, Id recordId) {
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        wrapper.addAll(getDocumentTypification(recordId, DNI_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    public static List<AttachmentFile> getBlock1MartaAttachments(List<AttachmentFile> wrapper, Id recordId) {

        List<Valoracion__c> lstVals = getValoracion(recordId);
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        wrapper.addAll(getDocumentTypification(lstVals[0].Id, DNI_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, DISMISSAL_LETTER_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, TERMINATION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, PAYROLLS_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    public static List<AttachmentFile> getBlock1MiguelAttachments(List<AttachmentFile> wrapper, Id recordId) {

        List<Valoracion__c> lstVals = getValoracion(recordId);
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        wrapper.addAll(getDocumentTypification(lstVals[0].Id, DNI_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, PARTICULAR_CONDITIONS_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, GENERAL_CONDITIONS_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, HEALTH_QUESTIONNAIRE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    public static List<AttachmentFile> getBlock1AlfredoAttachments(List<AttachmentFile> wrapper, Id recordId) {

        List<Valoracion__c> lstVals = getValoracion(recordId);
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        wrapper.addAll(getDocumentTypification(lstVals[0].Id, DNI_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, FAMILY_BOOK_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, INSS_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, JUDGMENT_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    // Method that receives the -VisibleAttachments- default wrapper, Valoracion__c sObject record Id and two booleans. The wrapper is returned indicating which documents are requested
    // and the status of each DocumentTypification__c record related to the Valoracion__c record.
    public static List<AttachmentFile> getBlock2Attachments(List<AttachmentFile> wrapper, Id valoracionId, Boolean hasDisabilityChecked, Boolean hasDependencyChecked, Boolean hasLifeInsurance) {

        List<Valoracion__c> lstVals = getValoracion(valoracionId);
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        // Save picklist values in a list
        List<String> lstAccountRegimeValues = new List<String>();
        if(!String.valueOf(lstVals[0].Regimen_SS__c).split(';').isEmpty()) {
            lstAccountRegimeValues = String.valueOf(lstVals[0].Regimen_SS__c).split(';');
        }

        // If the Valoracion__c record has "RETA" value for the Regimen_SS__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Certificado IAE' document is pending, in valoration or rejected
        if(lstAccountRegimeValues.contains(RETA_ACCOUNT_REGIME_SS)) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, IAE_CERTIFCATE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // If the Valoracion__c record has "RGSS" / "Trabajadores Hogar" / "Régimen del Mar" values for the Regimen_SS__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Contrato trabajo' document is pending, in valoration or rejected
        if(lstAccountRegimeValues.contains(GENERAL_REGIME_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(HOME_WORKERS_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(SEA_REGIME_ACCOUNT_REGIME_SS)) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // If the Valoracion__c record has "Funcionario - Clases Pasivas" value for the Regimen_SS__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Nombramiento' document is pending, in valoration or rejected
        if(lstAccountRegimeValues.contains(PASIVE_CLASSES_ACCOUNT_REGIME_SS)) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, NOMINATION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // If the -hasDisabilityChecked- method parameter is true
        // return the -VisibleAttachments- wrapper indicating if the 'Resolución discapacidad' document is pending, in valoration or rejected
        if(hasDisabilityChecked) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, DISABILITY_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // If the -hasDependencyChecked- method parameter is true
        // return the -VisibleAttachments- wrapper indicating if the 'Resolución dependencia' document is pending, in valoration or rejected
        if(hasDependencyChecked) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, DEPENDENCY_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(hasLifeInsurance) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, LIFE_INSURANCE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    // Method that receives the -VisibleAttachments- default wrapper, Valoracion__c sObject record Id and two booleans. The wrapper is returned indicating which documents are requested
    // and the status of each DocumentTypification__c record related to the Valoracion__c record.
    // This method only works for the Mauricio buyer
    public static List<AttachmentFile> getBlock2MauricioAttachments(List<AttachmentFile> wrapper, Id valoracionId, Boolean hasDisabilityChecked, Boolean hasDependencyChecked, Boolean hasLifeInsurance) {

        List<Valoracion__c> lstVals = getValoracion(valoracionId);
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        // Save Regimen_SS__c picklist values in a list
        List<String> lstAccountRegimeValues = new List<String>();
        if(!String.valueOf(lstVals[0].Regimen_SS__c).split(';').isEmpty()) {
            lstAccountRegimeValues = String.valueOf(lstVals[0].Regimen_SS__c).split(';');
        }

        // If the Valoracion__c record has "RETA" value for the Regimen_SS__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Certificado IAE' document is pending, in valoration or rejected
        if(lstAccountRegimeValues.contains(RETA_ACCOUNT_REGIME_SS)) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, IAE_CERTIFCATE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // If the Valoracion__c record has "RGSS" / "Trabajadores Hogar" / "Régimen del Mar" values for the Regimen_SS__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Contrato trabajo' document is pending, in valoration or rejected
        if(lstAccountRegimeValues.contains(GENERAL_REGIME_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(HOME_WORKERS_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(SEA_REGIME_ACCOUNT_REGIME_SS)) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // If the Valoracion__c record has "Funcionario - Clases Pasivas" value for the Regimen_SS__c field
        // return the -VisibleAttachments- wrapper indicating if the 'Nombramiento' document is pending, in valoration or rejected
        if(lstAccountRegimeValues.contains(PASIVE_CLASSES_ACCOUNT_REGIME_SS)) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, NOMINATION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // If the -hasDisabilityChecked- method parameter is true
        // return the -VisibleAttachments- wrapper indicating if the 'Resolución discapacidad' document is pending, in valoration or rejected
        if(hasDisabilityChecked) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, DISABILITY_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // If the -hasDependencyChecked- method parameter is true
        // return the -VisibleAttachments- wrapper indicating if the 'Resolución dependencia' document is pending, in valoration or rejected
        if(hasDependencyChecked) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, DEPENDENCY_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(hasLifeInsurance) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, LIFE_INSURANCE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        // return the -VisibleAttachments- wrapper indicating if the 'Recargo de prestaciones' document is pending, in valoration or rejected
        wrapper.addAll(getDocumentTypification(lstVals[0].Id, BENEFIT_SURCHARGE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    // Method that receives the -VisibleAttachments- default wrapper, Valoracion__c sObject record Id and a boolean. The wrapper is returned indicating which documents are requested
    // and the status of each DocumentTypification__c record related to the Valoracion__c record.
    // This method only works for the Mauricio buyer
    public static List<AttachmentFile> getBlock2PabloAttachments(List<AttachmentFile> wrapper, Id valoracionId, Boolean dependency, Boolean disability, Boolean hasLifeInsurance, Boolean workedAfterPension) {

        List<Valoracion__c> lstVals = getValoracion(valoracionId);
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        if(disability) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, DISABILITY_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(dependency) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, DEPENDENCY_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(hasLifeInsurance) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, LIFE_INSURANCE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(workedAfterPension) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, LABORAL_LIVE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    public static List<AttachmentFile> getBlock2MartaAttachments(List<AttachmentFile> wrapper, Id recordId) {

        List<Valoracion__c> lstVals = getValoracion(recordId);
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        wrapper.addAll(getDocumentTypification(lstVals[0].Id, INDEMNIFICATION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }


    public static List<AttachmentFile> getBlock2MiguelAttachments(List<AttachmentFile> wrapper, Id recordId) {

        List<Valoracion__c> lstVals = [SELECT Incapacity__c, DeathCertificate__c FROM Valoracion__c WHERE Id = :recordId];
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();

        if(lstVals[0].Incapacity__c) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, INSS_RESOLUTION_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, JUDGMENT_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(lstVals[0].DeathCertificate__c) {
            wrapper.addAll(getDocumentTypification(lstVals[0].Id, DEATH_CERTIFICATE_DOCUMENT_TYPIFICATION, mapDocumentsWithDocumentType));
        }

        if(!mapDocumentsWithDocumentType.isEmpty()) {
            wrapper = getAttachmentsFiles(mapDocumentsWithDocumentType, wrapper);
        }

        return wrapper;
    }

    // Method that receives an Id for a Valoracion__c sObject record, and two booleans. The method updated the record with the two booleans for the HasDisability__c and HasDependency__c fields-
    // Also checks the IncreasePensionSent__c record field.
    public static void updateIncreasePensionFields(Id valoracionId, Boolean hasDisabilityChecked, Boolean hasDependencyChecked, Boolean hasLifeInsurance) {
        
        Valoracion__c val = new Valoracion__c(Id = valoracionId);
        val.HasDisability__c = hasDisabilityChecked;
        val.HasDependency__c = hasDependencyChecked;
        val.HasLifeInsurance__c = hasLifeInsurance;
        val.IncreasePensionSent__c = true;

        update val;
    }


    // Method that receives an Id for a Valoration__c sObject record and returns all the DiseaseDetail__c sObject records related to it.
    public static List<DiseaseDetail__c> getValorationDiseases(String valId) {
        return [SELECT Id, Disease__r.Name, QuestionsAnswered__c FROM DiseaseDetail__c WHERE Valoracion__c = :valId];
    }

    // Method that receives an Id for a Valoracion__c sObject record, and a date. The method updated the record with the date parameter as the NotificationDate__c field.
    public static void updateValorationField(Id recordId, String value, String type, String fieldApiName) {

        Valoracion__c val = new Valoracion__c(Id = recordId);
        if(type == 'date') {
            List<String> dateParts = value.split('-');  
            val.put(fieldApiName, Date.newInstance(Integer.valueOf(dateParts[0]), Integer.valueOf(dateParts[1]), Integer.valueOf(dateParts[2])));

        } else if(type == 'checkbox') {
            val.put(fieldApiName, Boolean.valueOf(value));

        } else {
            val.put(fieldApiName, value);
        }
        update val;
    }


    // Method that receives an Id for a Valoracion__c sObject record, and a date. The method updated the record with the date parameter as the NotificationDate__c field.
    public static void updateINSSResolutionField(Id recordId, String value, String type, String fieldApiName) {

        List<INSSResolution__c> lstInss = getINSSResolutionByValoration(recordId);

        if(type == 'date') {
            List<String> dateParts = value.split('-');  
            lstInss[0].put(fieldApiName, Date.newInstance(Integer.valueOf(dateParts[0]), Integer.valueOf(dateParts[1]), Integer.valueOf(dateParts[2])));

        } else if(type == 'checkbox') {
            lstInss[0].put(fieldApiName, Boolean.valueOf(value));

        } else {
            lstInss[0].put(fieldApiName, value);
        }
        update lstInss;
    }


    // Method that receives an Id for a Valoracion__c sObject record, and a date. The method updated the record with the date parameter as the NotificationDate__c field.
    public static void updateINSSResolutionPensionFields(Id recordId, Boolean value) {
        INSSResolution__c record = new INSSresolution__c(Id = recordId, WorkedAfterPension__c = value, WorkedAfterPensionSent__c = true);
        update record;
    }


    public static void updateLossCauseFields(Id recordId, String fieldApiName) {
        Valoracion__c val = new Valoracion__c(Id = recordId);
        val.put(fieldApiName, true);
        val.put('LossCauseSent__c', true);
        update val;
    }


    /*
    *
    *   PRIVATE METHODS
    *
    */
    // Method that receives the Id of a Valoracion__c sObject record, the Type__c field picklist value, and a map for the Id of the related DocumentTypification__c record mapped by the Type__c field picklist value.
    // The method the -AttachmentFile- wrapper with the information of the lasr DocumentTypification__c record with the Type__c value.
    private static List<AttachmentFile> getDocumentTypification(String recordId, String docType, Map<Id, String> mapDocumentsWithDocumentType) {

        List<DocumentTypification__c> wrapperDoc = new List<DocumentTypification__c>(); 

        List<AttachmentFile> payrolls = new List<AttachmentFile>();
        AttachmentFile lastPayroll;

        if(MULTIPLE_ATTACHMENTS_DOCUMENT_TYPIFICATIONS.contains(docType)) {
            wrapperDoc = [SELECT Id, Status__c, RejectedReason__c, RejectedReasonDescription__c, LastPayroll__c, ReportType__c FROM DocumentTypification__c WHERE Valoracion__c = :recordId AND Type__c = :docType ORDER BY CreatedDate DESC];
    
        } else {
            wrapperDoc = [SELECT Id, Status__c, RejectedReason__c, RejectedReasonDescription__c FROM DocumentTypification__c WHERE Valoracion__c = :recordId AND Type__c = :docType ORDER BY CreatedDate DESC LIMIT 1];
        }

        List<AttachmentFile> lstAttachmentFiles = new List<AttachmentFile>();
        if(wrapperDoc.isEmpty()) {
            AttachmentFile wrapperFile = new AttachmentFile();
            wrapperFile.name = docType;
            wrapperFile.fileVisible = true;
            wrapperFile.fileNew = true;
            lstAttachmentFiles.add(wrapperFile);

        } else {
            for(DocumentTypification__c doc : wrapperDoc) {
                AttachmentFile wrapperFile = new AttachmentFile();
                wrapperFile.name = docType;
                wrapperFile.fileVisible = true;
                wrapperFile.fileNew = false;
                wrapperFile.documentTypificationId = doc.Id;

                wrapperFile.lastPayroll = MULTIPLE_ATTACHMENTS_DOCUMENT_TYPIFICATIONS.contains(docType) ? doc.lastPayroll__c : false;
                wrapperFile.medicalReportType = MULTIPLE_ATTACHMENTS_DOCUMENT_TYPIFICATIONS.contains(docType) ? doc.ReportType__c : '';

                if(doc.Status__c == REJECTED_STATUS_DOCUMENT_TYPIFICATION) {
                    wrapperFile.fileRejected = true;
                    wrapperFile.rejectedReason = doc.RejectedReason__c;
                    wrapperFile.rejectedReasonDescription = doc.RejectedReasonDescription__c;
                    mapDocumentsWithDocumentType.put(doc.Id, docType);
        
                } if(doc.Status__c == PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION) {
                    wrapperFile.fileInValidation = true;
                    mapDocumentsWithDocumentType.put(doc.Id, docType);
        
                } if(doc.Status__c == VALIDATED_STATUS_DOCUMENT_TYPIFICATION) {
                    wrapperFile.fileValidated = true;
                    mapDocumentsWithDocumentType.put(doc.Id, docType);
                }

                if(docType == PAYROLLS_DOCUMENT_TYPIFICATION && wrapperFile.lastPayroll) {
                    lastPayroll = wrapperFile;

                } else if(docType != PAYROLLS_DOCUMENT_TYPIFICATION) {
                    lstAttachmentFiles.add(wrapperFile);

                } else {
                    payrolls.add(wrapperFile);
                }
            }

            if(docType == PAYROLLS_DOCUMENT_TYPIFICATION && lastPayroll != null) {
                lastPayroll.payrollDocs = new List<AttachmentFile>();
                // lastPayroll.payrollDocs.add(lastPayroll);
                lastPayroll.payrollDocs.addAll(payrolls);
                lstAttachmentFiles.add(lastPayroll);
                
            } else if(docType == PAYROLLS_DOCUMENT_TYPIFICATION && lastPayroll == null) {
                lastPayroll = new AttachmentFile();
                lastPayroll.name = docType;
                lastPayroll.payrollDocs = new List<AttachmentFile>();
                lastPayroll.payrollDocs.addAll(payrolls);

                for(AttachmentFile file : payrolls) {
                    if(file.fileInValidation) {
                        lastPayroll.fileInValidation = true;
                        lastPayroll.fileNew = false;
                        break;
                    }
                }

                lstAttachmentFiles.add(lastPayroll);
            }
        }

        for(AttachmentFile doc : lstAttachmentFiles) {
            if((doc.fileValidated || doc.fileRejected) && String.isBlank(doc.fileAttachmentName)) {
                doc.fileAttachmentName = doc.Name;
            }
        }
        return lstAttachmentFiles;
    }

    // Method that receives a map with Id and type of the DocumentTypification__c sObject records requested and the -VisibleAttachments- wrapper.
    // The wrapper is returned with the title of the Content Document related to each DocumentTypification__c record.
    private static List<AttachmentFile> getAttachmentsFiles(Map<Id, String> mapDocumentsWithDocumentType, List<AttachmentFile> wrapper) {

        List<ContentDocumentLink> lstFileLinks = [SELECT Id, ContentDocument.Title, ContentDocument.FileExtension, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN :mapDocumentsWithDocumentType.keySet() ORDER BY ContentDocument.CreatedDate];
        
        // Save the Content Document Title in a map ordered by the type of document
        for(ContentDocumentLink fileLink : lstFileLinks) {
            for(AttachmentFile fileRecord : wrapper) {
                if(fileRecord.documentTypificationId == fileLink.LinkedEntityId) {
                    fileRecord.fileAttachmentName = fileLink.ContentDocument.Title;
                }

                if(fileRecord.payrollDocs != null) {
                    for(AttachmentFile payroll : fileRecord.payrollDocs) {
                        if(payroll.documentTypificationId == fileLink.LinkedEntityId) {
                            payroll.fileAttachmentName = fileLink.ContentDocument.Title;
                        }   
                    }
                }
            }
        }
        return wrapper;
    }


    /*
    *
    *   WRAPPER CLASSES
    *
    */
    public class AvailableBuyerPersonaWrapper {
        @AuraEnabled public Boolean antonio;
        @AuraEnabled public Boolean carolina;
        @AuraEnabled public Boolean mauricio;
        @AuraEnabled public Boolean montse;
        @AuraEnabled public Boolean pablo;
        @AuraEnabled public Boolean manuel;
        @AuraEnabled public Boolean marta;
        @AuraEnabled public Boolean miguel;
        @AuraEnabled public Boolean alfredo;
        @AuraEnabled public Boolean encarna;

        public AvailableBuyerPersonaWrapper() {}
    }

    public class AvailableBlocksWrapper {
        @AuraEnabled public Boolean homeScreenVisible;
        @AuraEnabled public Boolean block0ScreenVisible;
        @AuraEnabled public Boolean block1ScreenVisible;
        @AuraEnabled public Boolean block2ScreenVisible;
        @AuraEnabled public Boolean block4ScreenVisible;

        public AvailableBlocksWrapper(){
            this.homeScreenVisible = true;
        }
    }

    public class VisibleAttachments {
        @auraEnabled public List<AttachmentFile> files;

        public VisibleAttachments() {
            files = new List<AttachmentFile>();
        }
    }

    public class AttachmentFile {
        @AuraEnabled public String name;
        @AuraEnabled public boolean fileVisible;
        @AuraEnabled public boolean fileNew;
        @AuraEnabled public boolean fileInValidation;
        @Auraenabled public boolean fileValidated;
        @Auraenabled public boolean fileRejected;
        @Auraenabled public String fileAttachmentName;
        @AuraEnabled public String documentTypificationId;
        @AuraEnabled public String rejectedReason;
        @AuraEnabled public String rejectedReasonDescription;
        @AuraEnabled public Boolean lastPayroll;
        @AuraEnabled public String medicalReportType;
        @AuraEnabled public List<AttachmentFile> payrollDocs;

        AttachmentFile() {
            name = null;
            fileNew = true;
            fileInValidation = false;
            fileValidated = false;
            fileRejected = false;
            fileAttachmentName = '';
            lastPayroll = false;
            medicalReportType = '';
        }
    }

    public class IncreasePensionWrapper {
        @AuraEnabled public Boolean increasePensionSent;
        @AuraEnabled public Boolean hasDependency;
        @AuraEnabled public Boolean hasDisability;
        @AuraEnabled public Boolean hasLifeInsurance;

        public IncreasePensionWrapper() {
            increasePensionSent = false;
            hasDependency = false;
            hasDisability = false;
            hasLifeInsurance = false;
        }
    }

}