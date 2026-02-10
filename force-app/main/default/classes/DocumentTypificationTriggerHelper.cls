public without sharing class DocumentTypificationTriggerHelper {

    // Constants for Document Typification sObject types
    public static final String DNI_DOCUMENT_TYPIFICATION = 'DNI';
    public static final String LABORAL_LIVE_DOCUMENT_TYPIFICATION = 'Vida Laboral';
    public static final String CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION = 'Bases de Cotización';
    public static final String PROVIDED_SERVICES_DOCUMENT_TYPIFICATION = 'Certificado Servicios Prestados';
    public static final String LEAVE_REPORT_DOCUMENT_TYPIFICATION = 'Parte Baja';
    public static final String UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION = 'Resolución Paro';
    public static final String IAE_CERTIFCATE_DOCUMENT_TYPIFICATION = 'Certificado IAE';
    public static final String EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION = 'Contrato de trabajo';
    public static final String NOMINATION_DOCUMENT_TYPIFICATION = 'Nombramiento';
    public static final String DISABILITY_RESOLUTION_DOCUMENT_TYPIFICATION = 'Resolución discapacidad';
    public static final String DEPENDENCY_RESOLUTION_DOCUMENT_TYPIFICATION = 'Resolución dependencia';
    public static final String INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION = 'Resolución inicial INSS IP';
    public static final String INSS_RESOLUTION_DOCUMENT_TYPIFICATION = 'Resolución INSS';
    public static final String ICAMS_DOCUMENT_TYPIFICATION = 'Informe síntesis / Dictamen ICAMS (CAT)';
    public static final String BENEFIT_SURCHARGE_DOCUMENT_TYPIFICATION = 'Recargo de prestaciones';
    public static final String CIVIL_LIABILITY_INDEMNIFICATION_DOCUMENT_TYPIFICATION = 'Indemnización por responsabilidad civil';
    public static final String VL_DOCUMENTS_DOCUMENT_TYPIFICATION = 'Documentos VL';
    public static final String BC_DOCUMENTS_DOCUMENT_TYPIFICATION = 'Documentos BC';
    public static final String DISMISSAL_LETTER_DOCUMENT_TYPIFICATION = 'Carta de despido';
    public static final String TERMINATION_DOCUMENT_TYPIFICATION = 'Finiquito';
    public static final String PAYROLLS_DOCUMENT_TYPIFICATION = 'Nómina';
    public static final String INDEMNIFICATION_DOCUMENT_TYPIFICATION = 'Indemnización';
    public static final String PARTICULAR_CONDITIONS_DOCUMENT_TYPIFICATION = 'Condiciones Particulares';
    public static final String GENERAL_CONDITIONS_DOCUMENT_TYPIFICATION = 'Condiciones Generales';
    public static final String HEALTH_QUESTIONNAIRE_DOCUMENT_TYPIFICATION = 'Cuestionario de salud';
    public static final String JUDGMENT_DOCUMENT_TYPIFICATION = 'Sentencia';
    public static final String DEATH_CERTIFICATE_DOCUMENT_TYPIFICATION = 'Certificado de defunción';
    public static final String FAMILY_BOOK_DOCUMENT_TYPIFICATION = 'Libro de familia';
    public static final String LIFE_INSURANCE_DOCUMENT_TYPIFICATION = 'Seguro de vida';
    public static final String MEDICAL_REPORT_DOCUMENT_TYPIFICATION = 'Informe médico';

    // Constants for Account sObject Regimen_SS__c
    public static final String GENERAL_REGIME_ACCOUNT_REGIME_SS = 'Régimen General';
    public static final String RETA_ACCOUNT_REGIME_SS = 'RETA';
    public static final String HOME_WORKERS_ACCOUNT_REGIME_SS = 'Trabajadores del Hogar';
    public static final String SEA_REGIME_ACCOUNT_REGIME_SS = 'Régimen del Mar';
    public static final String PASIVE_CLASSES_ACCOUNT_REGIME_SS = 'Funcionario - Clases Pasivas';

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

    // Constants for Document Typification sObject status
    public static final String PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION = 'Pendiente de validar';
    public static final String VALIDATED_STATUS_DOCUMENT_TYPIFICATION = 'Validado';
    public static final String REJECTED_STATUS_DOCUMENT_TYPIFICATION = 'Rechazado';

    // Constants for the Laboral Situation Detail type picklist
    public static final String SICK_LEAVE_LABORAL_SITUATION_TYPE = 'Baja médica';
    public static final String UNEMPLOYED_LABORAL_SITUATION_TYPE = 'Desempleo';

    // Constant for the minimun number of payrolls attachmed
    public static final String ASSISTANCE_REPORT_TYPE = 'Asistencial';
    
    // Constant for documents to validate the status to send vida laboral and cotizacion to Heroku Web Service
    public static final List<String> VALID_SEND_FILE_HEROKU = new List<String> { 'Vida Laboral', 'Bases de Cotización', 'Parte Baja', 'Resolución Paro' };

    public static void checkAllDocumentsValidated(Map<Id, DocumentTypification__c> mapRecords) {

        // Save all valoration ids of validated document typifications
        Set<Id> valorationIds = new Set<Id>();
        for(DocumentTypification__c doc : mapRecords.values()) {
            if(doc.Status__c == VALIDATED_STATUS_DOCUMENT_TYPIFICATION) {
                valorationIds.add(doc.Valoracion__c);
            }
        }

        // Save Valoration records
        Map<Id, Valoracion__c> mapValorations = new Map<Id, Valoracion__c>();
        for(Valoracion__c val : [SELECT Id, BuyerPersona__c, Stage__c, OtherRegimes__c, HasDependency__c, HasDisability__c, HasLifeInsurance__c, Incapacity__c, DeathCertificate__c, Regimen_SS__c, PermanentIncapacityDocument__c 
        FROM Valoracion__c WHERE Id IN :valorationIds]) {
            mapValorations.put(val.Id, val);
        }

        if(!mapValorations.isEmpty()) {

            // Get the required document typifications depending on the valoration buyer and block
            Map<Id, Set<String>> valorationRequiredDocs = getRequiredDocuments(mapValorations);

            // Map the disease details resolution records for each valoration
            Map<Id, Set<Id>> mapValorationDisease = new Map<Id, Set<Id>>();
            Set<Id> ids = new Set<Id>();
            Set<Id> mains = new Set<Id>();
            for(DiseaseDetail__c disease : [SELECT Id, Valoracion__c, Main_Disease__c FROM DiseaseDetail__c WHERE Valoracion__c IN :mapValorations.keySet()]) {
                if(mapValorationDisease.get(disease.Valoracion__c) != null) {
                    ids = mapValorationDisease.get(disease.Valoracion__c);
                }
                ids.add(disease.Id);
                mapValorationDisease.put(disease.Valoracion__c, ids);
                if(disease.Main_Disease__c == true){
                    mains.add(disease.Id);
                }
            }

            Boolean diseaseMain = false;

            // Loop the pending and validated document typifications from the valorations
            for(DocumentTypification__c doc : [SELECT Id, Type__c, Valoracion__c, Status__c, LastPayroll__c, ReportType__c, DiseaseDetail__c FROM DocumentTypification__c 
            WHERE Valoracion__c IN :mapValorations.keySet() AND (Status__c = :VALIDATED_STATUS_DOCUMENT_TYPIFICATION)]) {

                Set<String> requiredDocs = valorationRequiredDocs.get(doc.Valoracion__c);
                if(requiredDocs != null && !requiredDocs.isEmpty() && requiredDocs.contains(doc.Type__c)) {

                    if((doc.Type__c == PAYROLLS_DOCUMENT_TYPIFICATION && doc.LastPayroll__c)) {
                        requiredDocs.remove(doc.Type__c);
                        valorationRequiredDocs.put(doc.Valoracion__c, requiredDocs);

                    } else if(doc.Type__c == MEDICAL_REPORT_DOCUMENT_TYPIFICATION && doc.ReportType__c == ASSISTANCE_REPORT_TYPE) {

                        if(mains.contains(doc.DiseaseDetail__c)) diseaseMain = true;

                        Set<Id> diseaseIds = mapValorationDisease.get(doc.Valoracion__c);
                        ids.remove(doc.DiseaseDetail__c);
                        mapValorationDisease.put(doc.Valoracion__c, ids);

                        if(mapValorationDisease.get(doc.Valoracion__c).isEmpty()) {
                            requiredDocs.remove(doc.Type__c);
                            valorationRequiredDocs.put(doc.Valoracion__c, requiredDocs);
                        }

                    } else if(doc.Type__c != PAYROLLS_DOCUMENT_TYPIFICATION && doc.Type__c != MEDICAL_REPORT_DOCUMENT_TYPIFICATION) {
                        requiredDocs.remove(doc.Type__c);
                        valorationRequiredDocs.put(doc.Valoracion__c, requiredDocs);
                    }
                }
            }

            // Update the indicated valorations to the next stage
            List<Valoracion__c> lstUpdateVals = new List<Valoracion__c>();
            for(String valId : mapValorations.keySet()) {

                if(diseaseMain == true || (valorationRequiredDocs.get((valId)) != null && valorationRequiredDocs.get((valId)).isEmpty())) {
                    String stage;

                    if( diseaseMain == true && (mapValorations.get(valId).Stage__c == VALORACION_BLOCK2_STAGE || mapValorations.get(valId).Stage__c == VALORACION_BLOCK3_STAGE)){
                        stage = VALORACION_PRE3_STAGE;

                    } else if(mapValorations.get(valId).Stage__c == VALORACION_BLOCK0_STAGE) {
                        stage = VALORACION_PRE0_STAGE;

                    } else if((mapValorations.get(valId).Stage__c == VALORACION_PRE0_STAGE || mapValorations.get(valId).Stage__c == VALORACION_BLOCK1_STAGE)) {
                        stage = VALORACION_PRE1_STAGE;

                    } else if(mapValorations.get(valId).Stage__c == VALORACION_PRE1_STAGE || mapValorations.get(valId).Stage__c == VALORACION_BLOCK2_STAGE) {
                        stage = VALORACION_PRE2_STAGE;

                    }

                    if(stage != null) {
                        lstUpdateVals.add(
                            new Valoracion__c(
                                Id = valId,
                                Stage__c = stage
                            )
                        );
                    }
                }
            }

            update lstUpdateVals;
        }
    }

    public static ValorationDocuments getAllRequiredDocuments(Valoracion__c val) {

        // Map the laboral situation details records for each valoration
        Map<Id, LaborSituationDetail__c> mapLaboralSituations = new Map<Id, LaborSituationDetail__c>();
        for(LaborSituationDetail__c laboral : [SELECT Id, Type__c, Valoracion__c FROM LaborSituationDetail__c WHERE Valoracion__c = :val.Id AND Active__c = true]) {
            mapLaboralSituations.put(laboral.Valoracion__c, laboral);
        }

        // Map the INSS resolution records for each valoration
        Map<Id, INSSResolution__c> mapINSSResolutions = new Map<Id, INSSResolution__c>();
        for(INSSResolution__c inss : [SELECT Id, WorkedAfterPension__c, Valoration__c FROM INSSResolution__c WHERE Valoration__c = :val.Id]) {
            mapINSSResolutions.put(inss.Valoration__c, inss);
        }

        Set<String> setDiseases = new Set<String>();
        for(DiseaseDetail__c disease : [SELECT Id, Disease__r.Name FROM DiseaseDetail__c WHERE Valoracion__c = :val.Id]) {
            setDiseases.add(disease.Disease__r.Name);
        }

        Map<Id, Set<String>> block0Docs = new Map<Id, Set<String>>();
        Map<Id, Set<String>> block1Docs = new Map<Id, Set<String>>();
        Map<Id, Set<String>> block2Docs = new Map<Id, Set<String>>();
        Map<Id, Set<String>> block3Docs = new Map<Id, Set<String>>();

        // If valoration buyer is Carolina, Pablo or Manuel get block 0 docs
        if(val.BuyerPersona__c == CAROLINA_BUYER_PERSONA || val.BuyerPersona__c == PABLO_BUYER_PERSONA || val.BuyerPersona__c == MANUEL_BUYER_PERSONA) {
            block0Docs.put(val.Id, getCarolinaBlock0(val));
        }

        // If valoration buyer is Montse get block 0 docs
        if(val.BuyerPersona__c == MONTSE_BUYER_PERSONA){
            block0Docs.put(val.Id, getMontseBlock0(val));
        }        

        // Get valoration Block 1 docs
        // Buyer Persona is Antonio or Carolina
        if(val.BuyerPersona__c == ANTONIO_BUYER_PERSONA || val.BuyerPersona__c == CAROLINA_BUYER_PERSONA) {
            block1Docs.put(val.Id, getAntonioBlock1(val, mapLaboralSituations.get(val.Id)));
        }

        // Buyer Persona is Mauricio
        if(val.BuyerPersona__c == MAURICIO_BUYER_PERSONA) {
            block1Docs.put(val.Id, getMauricioBlock1(val, mapLaboralSituations.get(val.Id)));
        }

        // Buyer Persona is Montse, Pablo, Manuel or Encarna
        if(val.BuyerPersona__c == MONTSE_BUYER_PERSONA || val.BuyerPersona__c == PABLO_BUYER_PERSONA || val.BuyerPersona__c == MANUEL_BUYER_PERSONA || val.BuyerPersona__c == ENCARNA_BUYER_PERSONA) {
            block1Docs.put(val.Id, getMontseBlock1(val));
        }

        // Buyer Persona is Marta
        if(val.BuyerPersona__c == MARTA_BUYER_PERSONA) {
            block1Docs.put(val.Id, getMartaBlock1(val));
        }

        // Buyer Persona is Miguel
        if(val.BuyerPersona__c == MIGUEL_BUYER_PERSONA) {
            block1Docs.put(val.Id, getMiguelBlock1(val));
        }

        // Buyer Persona is Alfredo
        if(val.BuyerPersona__c == ALFREDO_BUYER_PERSONA) {
            block1Docs.put(val.Id, getAlfredoBlock1(val));
        }
        

        // Get valoration Block 2 docs
        // Buyer Persona is Antonio or Carolina
        if(val.BuyerPersona__c == ANTONIO_BUYER_PERSONA || val.BuyerPersona__c == CAROLINA_BUYER_PERSONA) {
            block2Docs.put(val.Id, getAntonioBlock2(val));
        }

        // Buyer Persona is Mauricio
        if(val.BuyerPersona__c == MAURICIO_BUYER_PERSONA) {
            block2Docs.put(val.Id, getMauricioBlock2(val));
        }

        // Buyer Persona is Pablo or Manuel 
        if(val.BuyerPersona__c == PABLO_BUYER_PERSONA || val.BuyerPersona__c == MANUEL_BUYER_PERSONA) {
            block2Docs.put(val.Id, getPabloBlock2(val, mapINSSResolutions.get(val.Id)));
        }
        
        // Buyer Persona is Montse
        if(val.BuyerPersona__c == MONTSE_BUYER_PERSONA) {
            block2Docs.put(val.Id, getMontseBlock2(val, mapINSSResolutions.get(val.Id)));
        }

        // Buyer Persona is Miguel
        if(val.BuyerPersona__c == MIGUEL_BUYER_PERSONA) {
            block2Docs.put(val.Id, getMiguelBlock2(val));
        }

        // Buyer Persona is Encarna
        if(val.BuyerPersona__c == ENCARNA_BUYER_PERSONA) {
            block2Docs.put(val.Id, getEncarnaBlock2(val));
        }

        // Get valoration Block 3 docs
        // Buyer Persona is Antonio or Carolina
        if(val.BuyerPersona__c != MARTA_BUYER_PERSONA && val.BuyerPersona__c != ALFREDO_BUYER_PERSONA) {
            block3Docs.put(val.Id, setDiseases);
        }

        ValorationDocuments documents = new ValorationDocuments();
        documents.block0Docs = new List<String>(block0Docs.get(val.Id));
        documents.block1Docs = new List<String>(block1Docs.get(val.Id));
        documents.block2Docs = new List<String>(block2Docs.get(val.Id));
        documents.block3Docs = new List<String>(block3Docs.get(val.Id));

        return documents;
    }

    /*
    *
    *   PRIVATE METHODS
    *
    */
    private static Map<Id, Set<String>> getRequiredDocuments(Map<Id, Valoracion__c> mapValorations) {

        // Map the laboral situation details records for each valoration
        Map<Id, LaborSituationDetail__c> mapLaboralSituations = new Map<Id, LaborSituationDetail__c>();
        for(LaborSituationDetail__c laboral : [SELECT Id, Type__c, Valoracion__c FROM LaborSituationDetail__c WHERE Valoracion__c IN :mapValorations.keySet() AND Active__c = true]) {
            mapLaboralSituations.put(laboral.Valoracion__c, laboral);
        }

        // Map the INSS resolution records for each valoration
        Map<Id, INSSResolution__c> mapINSSResolutions = new Map<Id, INSSResolution__c>();
        for(INSSResolution__c inss : [SELECT Id, WorkedAfterPension__c, Valoration__c FROM INSSResolution__c WHERE Valoration__c IN :mapValorations.keySet()]) {
            mapINSSResolutions.put(inss.Valoration__c, inss);
        }

        Map<Id, Set<String>> valorationRequiredDocs = new Map<Id, Set<String>>();
        for(Valoracion__c val : mapValorations.values()) {

            // Valoration stage is Block 0
            if(val.Stage__c == VALORACION_BLOCK0_STAGE) {
                valorationRequiredDocs.put(val.Id, getCarolinaBlock0(val));
            }
            
            // Valoration stage is Block 1 or PRE0
            if(val.Stage__c == VALORACION_PRE0_STAGE || val.Stage__c == VALORACION_BLOCK1_STAGE) {

                // Buyer Persona is Antonio or Carolina
                if(val.BuyerPersona__c == ANTONIO_BUYER_PERSONA || val.BuyerPersona__c == CAROLINA_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getAntonioBlock1(val, mapLaboralSituations.get(val.Id)));
                }

                // Buyer Persona is Mauricio
                if(val.BuyerPersona__c == MAURICIO_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getMauricioBlock1(val, mapLaboralSituations.get(val.Id)));
                }

                // Buyer Persona is Montse, Pablo, Manuel or Encarna
                if(val.BuyerPersona__c == MONTSE_BUYER_PERSONA || val.BuyerPersona__c == PABLO_BUYER_PERSONA || val.BuyerPersona__c == MANUEL_BUYER_PERSONA || val.BuyerPersona__c == ENCARNA_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getMontseBlock1(val));
                }

                // Buyer Persona is Marta
                if(val.BuyerPersona__c == MARTA_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getMartaBlock1(val));
                }

                // Buyer Persona is Miguel
                if(val.BuyerPersona__c == MIGUEL_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getMiguelBlock1(val));
                }

                // Buyer Persona is Alfredo
                if(val.BuyerPersona__c == ALFREDO_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getAlfredoBlock1(val));
                }
            }

            // Valoration stage is Block 2 or PRE1
            if(val.Stage__c == VALORACION_PRE1_STAGE || val.Stage__c == VALORACION_BLOCK2_STAGE) {

                // Buyer Persona is Antonio or Carolina
                if(val.BuyerPersona__c == ANTONIO_BUYER_PERSONA || val.BuyerPersona__c == CAROLINA_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getAntonioBlock2(val));
                }

                // Buyer Persona is Mauricio
                if(val.BuyerPersona__c == MAURICIO_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getMauricioBlock2(val));
                }

                // Buyer Persona is Pablo or Manuel
                if(val.BuyerPersona__c == PABLO_BUYER_PERSONA || val.BuyerPersona__c == MANUEL_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getPabloBlock2(val, mapINSSResolutions.get(val.Id)));
                }

                // Buyer Persona is Montse
                if(val.BuyerPersona__c == MONTSE_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getMontseBlock2(val, mapINSSResolutions.get(val.Id)));
                }

                // Buyer Persona is Miguel
                if(val.BuyerPersona__c == MIGUEL_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getMiguelBlock2(val));
                }

                // Buyer Persona is Encarna
                if(val.BuyerPersona__c == ENCARNA_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, getEncarnaBlock2(val));
                }
            }

            // Valoration stage is Block 3 or PRE2
            if(val.Stage__c == VALORACION_PRE2_STAGE || val.Stage__c == VALORACION_BLOCK2_STAGE || val.Stage__c == VALORACION_BLOCK3_STAGE) {

                // Buyer Persona is not Marta and not Alfredo
                if(val.BuyerPersona__c != MARTA_BUYER_PERSONA && val.BuyerPersona__c != ALFREDO_BUYER_PERSONA) {
                    valorationRequiredDocs.put(val.Id, new Set<String>{MEDICAL_REPORT_DOCUMENT_TYPIFICATION});
                }
            }
        }

        return valorationRequiredDocs;
    }


    private static Set<String> getCarolinaBlock0(Valoracion__c val) {

        Set<String> documentTypes = new Set<String>();

        // Resolución inicial INSS is required
        documentTypes.add(INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION);
        // ICAMS is required
        documentTypes.add(ICAMS_DOCUMENT_TYPIFICATION);
        
        return documentTypes;
    }

    private static Set<String> getMontseBlock0(Valoracion__c val) {

        Set<String> documentTypes = new Set<String>();

        // Resolución inicial INSS is required
        documentTypes.add(INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION);
        // ICAMS is required
        documentTypes.add(ICAMS_DOCUMENT_TYPIFICATION);
        
        return documentTypes;
    }

    private static Set<String> getAntonioBlock1(Valoracion__c val, LaborSituationDetail__c laboralSituation) {

        Set<String> documentTypes = new Set<String>();
        
        // DNI is required
        documentTypes.add(DNI_DOCUMENT_TYPIFICATION);

        // Save Account record Regimen_SS__c picklist values in a list
        List<String> lstAccountRegimeValues = new List<String>();
        if(!String.isEmpty(val.Regimen_SS__c)) {
            lstAccountRegimeValues = String.valueOf(val.Regimen_SS__c).split(';');
        }

        // Vida laboral and bases de cotización is required
        if((lstAccountRegimeValues.contains(GENERAL_REGIME_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(RETA_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(HOME_WORKERS_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(SEA_REGIME_ACCOUNT_REGIME_SS)) || val.OtherRegimes__c) {
            documentTypes.add(LABORAL_LIVE_DOCUMENT_TYPIFICATION);
            documentTypes.add(CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION);

        // Servicios prestados is required
        } if(lstAccountRegimeValues.contains(PASIVE_CLASSES_ACCOUNT_REGIME_SS)) {
            documentTypes.add(PROVIDED_SERVICES_DOCUMENT_TYPIFICATION);
        }

        // Parte médico is required
        if(laboralSituation != null && laboralSituation.Type__c == SICK_LEAVE_LABORAL_SITUATION_TYPE) {
            documentTypes.add(LEAVE_REPORT_DOCUMENT_TYPIFICATION);
        }

        // Resolución Paro is required
        if(laboralSituation != null && laboralSituation.Type__c ==  UNEMPLOYED_LABORAL_SITUATION_TYPE) {
            documentTypes.add(UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION);
        }

        return documentTypes;
    }

    private static Set<String> getMauricioBlock1(Valoracion__c val, LaborSituationDetail__c laboralSituation) {

        Set<String> documentTypes = new Set<String>();

        // DNI is required
        documentTypes.add(DNI_DOCUMENT_TYPIFICATION);

        // Save Account record Regimen_SS__c picklist values in a list
        List<String> lstAccountRegimeValues = new List<String>();
        if(!String.valueOf(val.Regimen_SS__c).split(';').isEmpty()) {
            lstAccountRegimeValues = String.valueOf(val.Regimen_SS__c).split(';');
        }

        // DNI is required  
        if(lstAccountRegimeValues.contains(HOME_WORKERS_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(SEA_REGIME_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(GENERAL_REGIME_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(RETA_ACCOUNT_REGIME_SS) || val.OtherRegimes__c) {
            documentTypes.add(LABORAL_LIVE_DOCUMENT_TYPIFICATION);
            documentTypes.add(CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION);

        // Certificación Servicios Prestados is required
        } if(lstAccountRegimeValues.contains(PASIVE_CLASSES_ACCOUNT_REGIME_SS)) {
            documentTypes.add(PROVIDED_SERVICES_DOCUMENT_TYPIFICATION);
        }

        // Parte de Baja is required
        documentTypes.add(LEAVE_REPORT_DOCUMENT_TYPIFICATION);

        // Resolución Paro is required
        if(laboralSituation.Type__c ==  UNEMPLOYED_LABORAL_SITUATION_TYPE) {
            documentTypes.add(UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION);
        }

        // Nóminas is required
        documentTypes.add(PAYROLLS_DOCUMENT_TYPIFICATION);

        return documentTypes;
    }

    private static Set<String> getMontseBlock1(Valoracion__c val) {

        Set<String> documentTypes = new Set<String>();

        // DNI is required
        documentTypes.add(DNI_DOCUMENT_TYPIFICATION);
        
        return documentTypes;
    }

    private static Set<String> getMontseBlock2(Valoracion__c val, INSSResolution__c inss) {

        Set<String> documentTypes = new Set<String>();

        if(val.HasDisability__c) {
            documentTypes.add(DISABILITY_RESOLUTION_DOCUMENT_TYPIFICATION);
        }

        if(val.HasDependency__c) {
            documentTypes.add(DEPENDENCY_RESOLUTION_DOCUMENT_TYPIFICATION);
        }

        if(val.HasLifeInsurance__c) {
            documentTypes.add(LIFE_INSURANCE_DOCUMENT_TYPIFICATION);
        }

        if(inss != null) {
            documentTypes.add(LABORAL_LIVE_DOCUMENT_TYPIFICATION);
            documentTypes.add(CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION);
        }

        return documentTypes;
    }

    private static Set<String> getMartaBlock1(Valoracion__c val) {

        Set<String> documentTypes = new Set<String>();

        documentTypes.add(DNI_DOCUMENT_TYPIFICATION);
        documentTypes.add(DISMISSAL_LETTER_DOCUMENT_TYPIFICATION);
        documentTypes.add(EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION);
        documentTypes.add(TERMINATION_DOCUMENT_TYPIFICATION);
        documentTypes.add(PAYROLLS_DOCUMENT_TYPIFICATION);

        return documentTypes;
    }

    private static Set<String> getMiguelBlock1(Valoracion__c val) {

        Set<String> documentTypes = new Set<String>();

        documentTypes.add(DNI_DOCUMENT_TYPIFICATION);
        documentTypes.add(PARTICULAR_CONDITIONS_DOCUMENT_TYPIFICATION);
        documentTypes.add(GENERAL_CONDITIONS_DOCUMENT_TYPIFICATION);
        documentTypes.add(HEALTH_QUESTIONNAIRE_DOCUMENT_TYPIFICATION);

        return documentTypes;
    }

    private static Set<String> getAlfredoBlock1(Valoracion__c val) {

        Set<String> documentTypes = new Set<String>();

        documentTypes.add(DNI_DOCUMENT_TYPIFICATION);
        documentTypes.add(FAMILY_BOOK_DOCUMENT_TYPIFICATION);

        if(val.PermanentIncapacityDocument__c == INSS_RESOLUTION_DOCUMENT_TYPIFICATION) {
            documentTypes.add(INSS_RESOLUTION_DOCUMENT_TYPIFICATION);

        } else if(val.PermanentIncapacityDocument__c == JUDGMENT_DOCUMENT_TYPIFICATION) {
            documentTypes.add(JUDGMENT_DOCUMENT_TYPIFICATION);

        } else {
            documentTypes.add(INSS_RESOLUTION_DOCUMENT_TYPIFICATION);
            documentTypes.add(JUDGMENT_DOCUMENT_TYPIFICATION);
        }

        return documentTypes;
    }

    private static Set<String> getAntonioBlock2(Valoracion__c val) {

        Set<String> documentTypes = new Set<String>();

        // Save Account record Regimen_SS__c picklist values in a list
        List<String> lstAccountRegimeValues = new List<String>();
        if(!String.isBlank(val.Regimen_SS__c)) {
            lstAccountRegimeValues = String.valueOf(val.Regimen_SS__c).split(';');
        }

        // Certificado IAE is required
        if(lstAccountRegimeValues.contains(RETA_ACCOUNT_REGIME_SS)) {
            documentTypes.add(IAE_CERTIFCATE_DOCUMENT_TYPIFICATION);
        }

        // Contrato trabajo document is required
        if(lstAccountRegimeValues.contains(GENERAL_REGIME_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(HOME_WORKERS_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(SEA_REGIME_ACCOUNT_REGIME_SS)) {
            documentTypes.add(EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION);
        }

        // Nombramiento is required
        if(lstAccountRegimeValues.contains(PASIVE_CLASSES_ACCOUNT_REGIME_SS)) {
            documentTypes.add(NOMINATION_DOCUMENT_TYPIFICATION);
        }

        // Resolución discapacidad is required
        if(val.HasDisability__c) {
            documentTypes.add(DISABILITY_RESOLUTION_DOCUMENT_TYPIFICATION);
        }

        // Resolución dependencia is required
        if(val.HasDependency__c) {
            documentTypes.add(DEPENDENCY_RESOLUTION_DOCUMENT_TYPIFICATION);
        }

        // Seguro de vida is required
        if(val.HasLifeInsurance__c) {
            documentTypes.add(LIFE_INSURANCE_DOCUMENT_TYPIFICATION);
        }

        return documentTypes;
    }

    private static Set<String> getMauricioBlock2(Valoracion__c val) {

        Set<String> documentTypes = new Set<String>();

        // Save Regimen_SS__c picklist values in a list
        List<String> lstAccountRegimeValues = new List<String>();
        if(!String.valueOf(val.Regimen_SS__c).split(';').isEmpty()) {
            lstAccountRegimeValues = String.valueOf(val.Regimen_SS__c).split(';');
        }

        // Certificado IAE is required
        if(lstAccountRegimeValues.contains(RETA_ACCOUNT_REGIME_SS)) {
            documentTypes.add(IAE_CERTIFCATE_DOCUMENT_TYPIFICATION);
        }

        // Contrato trabajo is required
        if(lstAccountRegimeValues.contains(GENERAL_REGIME_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(HOME_WORKERS_ACCOUNT_REGIME_SS) || lstAccountRegimeValues.contains(SEA_REGIME_ACCOUNT_REGIME_SS)) {
            documentTypes.add(EMPLOYMENT_CONTRACT_DOCUMENT_TYPIFICATION);
        }

        // Nombramiento is required
        if(lstAccountRegimeValues.contains(PASIVE_CLASSES_ACCOUNT_REGIME_SS)) {
            documentTypes.add(NOMINATION_DOCUMENT_TYPIFICATION);
        }

        // Resolución discapacidad is required
        if(val.HasDisability__c) {
            documentTypes.add(DISABILITY_RESOLUTION_DOCUMENT_TYPIFICATION);
        }

        // Resolución dependencia is required
        if(val.HasDependency__c) {
            documentTypes.add(DEPENDENCY_RESOLUTION_DOCUMENT_TYPIFICATION);
        }

        // Seguro de vida is required
        if(val.HasLifeInsurance__c) {
            documentTypes.add(LIFE_INSURANCE_DOCUMENT_TYPIFICATION);
        }

        // Recargo de prestaciones and Indemnización por responsabilidad civil are required
        documentTypes.add(BENEFIT_SURCHARGE_DOCUMENT_TYPIFICATION);

        return documentTypes;
    }

    private static Set<String> getPabloBlock2(Valoracion__c val, INSSResolution__c inss) {

        Set<String> documentTypes = new Set<String>();

        if(val.HasDisability__c) {
            documentTypes.add(DISABILITY_RESOLUTION_DOCUMENT_TYPIFICATION);
        }

        if(val.HasDependency__c) {
            documentTypes.add(DEPENDENCY_RESOLUTION_DOCUMENT_TYPIFICATION);
        }

        if(val.HasLifeInsurance__c) {
            documentTypes.add(LIFE_INSURANCE_DOCUMENT_TYPIFICATION);
        }

        if(inss != null && inss.WorkedAfterPension__c) {
            documentTypes.add(LABORAL_LIVE_DOCUMENT_TYPIFICATION);
            documentTypes.add(CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION);
        }

        return documentTypes;
    }

    // private static Set<String> getMartaBlock2(Valoracion__c val) {

    //     Set<String> documentTypes = new Set<String>();

    //     documentTypes.add(INDEMNIFICATION_DOCUMENT_TYPIFICATION);

    //     return documentTypes;
    // }

    private static Set<String> getMiguelBlock2(Valoracion__c val) {

        Set<String> documentTypes = new Set<String>();

        if(val.Incapacity__c) {
            documentTypes.add(INSS_RESOLUTION_DOCUMENT_TYPIFICATION);
            documentTypes.add(JUDGMENT_DOCUMENT_TYPIFICATION);
        }

        if(val.DeathCertificate__c) {
            documentTypes.add(DEATH_CERTIFICATE_DOCUMENT_TYPIFICATION);
        }

        return documentTypes;
    }


    private static Set<String> getEncarnaBlock2(Valoracion__c val) {

        Set<String> documentTypes = new Set<String>();

        // Resolución inicial INSS is required
        documentTypes.add(INSS_INITIAL_RESOLUTION_DOCUMENT_TYPIFICATION);
        
        return documentTypes;
    }

    /*
    *
    *   WRAPPERS
    *
    */
    public class ValorationDocuments {
        @AuraEnabled public List<String> block0Docs;
        @AuraEnabled public List<String> block1Docs;
        @AuraEnabled public List<String> block2Docs;
        @AuraEnabled public List<String> block3Docs;

        public ValorationDocuments() {}
    }
}