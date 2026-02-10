public with sharing class ValDocumentsHelper {

    // ---- CONSTANTES ----
    public static final String DNI = 'DNI';
    public static final String VIDA_LABORAL = 'Vida Laboral';
    public static final String BASES_COTIZACION = 'Bases de Cotización';
    public static final String CERTIFICADO_SERVICIOS = 'Certificado Servicios Prestados';
    public static final String PARTE_BAJA = 'Parte Baja';
    public static final String RESOLUCION_PARO = 'Resolución Paro';
    public static final String IAE = 'Certificado IAE';
    public static final String CONTRATO = 'Contrato de trabajo';
    public static final String NOMBRAMIENTO = 'Nombramiento';
    public static final String DISCAPACIDAD = 'Resolución discapacidad';
    public static final String DEPENDENCIA = 'Resolución dependencia';
    public static final String INSS_RESOLUCION = 'Resolución INSS';
    public static final String ICAMS = 'Informe síntesis / Dictamen ICAMS (CAT)';
    public static final String RECARGO = 'Recargo de prestaciones';
    public static final String SENTENCIA = 'Sentencia';
    public static final String CERT_DEFUNCION = 'Certificado de defunción';
    public static final String LIBRO_FAMILIA = 'Libro de familia';
    public static final String SEGURO_VIDA = 'Seguro de vida';
    public static final String CUESTIONARIO_SALUD = 'Cuestionario de salud';
    public static final String CONDICIONES_PARTICULARES = 'Condiciones Particulares';
    public static final String CONDICIONES_GENERALES = 'Condiciones Generales';
    public static final String NOMINA = 'Nómina';
    public static final String CARTA_DESPIDO = 'Carta de despido';
    public static final String FINIQUITO = 'Finiquito';
    public static final String INSS_RESOLUCION_INICIAL = 'Resolución inicial INSS IP';
    public static final String INFORME_MEDICO = 'Informe médico';


    // ---- ESTADOS DE LOS DOCUMENTOS----
    public static final String PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION = 'Pendiente de validar';
    public static final String VALIDATED_STATUS_DOCUMENT_TYPIFICATION = 'Validado';
    public static final String REJECTED_STATUS_DOCUMENT_TYPIFICATION = 'Rechazado';





    // ---- CONFIGURACIÓN por Buyer Persona ----
    private static final Map<String, List<String>> BUYER_PERSONA_DOCUMENTS = new Map<String, List<String>>{
        'persona_1' => new List<String>{DNI},
        'persona_8' => new List<String>{DNI, INSS_RESOLUCION, ICAMS},
        'persona_11' => new List<String>{DNI},
        'persona_9' => new List<String>{DNI, INSS_RESOLUCION, ICAMS},
        'persona_3' => new List<String>{DNI, INSS_RESOLUCION},
        'persona_4' => new List<String>{DNI, INSS_RESOLUCION, ICAMS, INSS_RESOLUCION_INICIAL, ICAMS},
        'persona_5' => new List<String>{DNI, CONTRATO, CARTA_DESPIDO, FINIQUITO, NOMINA},
        'persona_6' => new List<String>{DNI, CONDICIONES_PARTICULARES, CONDICIONES_GENERALES, CUESTIONARIO_SALUD, CERT_DEFUNCION, SENTENCIA, INSS_RESOLUCION}, //ES NECESARIO CREAR ENFERMEDADES
        'persona_16' => new List<String>{DNI, LIBRO_FAMILIA, INSS_RESOLUCION, SENTENCIA}, 
        'persona_2' => new List<String>{DNI, INSS_RESOLUCION_INICIAL} //Alta, encarna es necesario crear enfermedades.
    };

    @AuraEnabled
    public static List<ValAttachmentFile> getAllDiseaseDocuments(Id valoracionId, string buyerPersona, Map<Id, String> docMap) {
        // 1. Obtener enfermedades
        Map<Id, String> diseaseNames = new Map<Id, String>();
        for (DiseaseDetail__c d : [
            SELECT Id, Name
            FROM DiseaseDetail__c
            WHERE Valoracion__c = :valoracionId
        ]) {
            diseaseNames.put(d.Id, d.Name);
        }
    
        // 2. Obtener documentos por enfermedad
        List<DocumentTypification__c> docs = [
            SELECT Id, Status__c, RejectedReason__c, RejectedReasonDescription__c,
                   DiseaseDetail__c, Type__c
            FROM DocumentTypification__c
            WHERE DiseaseDetail__c IN :diseaseNames.keySet()
            AND Type__c = 'Informe médico'
            ORDER BY LastModifiedDate DESC
        ];
    
        Map<Id, List<DocumentTypification__c>> groupedDocs = new Map<Id, List<DocumentTypification__c>>();
        for (DocumentTypification__c doc : docs) {
            if (!groupedDocs.containsKey(doc.DiseaseDetail__c)) {
                groupedDocs.put(doc.DiseaseDetail__c, new List<DocumentTypification__c>());
            }
            groupedDocs.get(doc.DiseaseDetail__c).add(doc);
        }
    
        List<ValAttachmentFile> result = new List<ValAttachmentFile>();
        Map<Id, String> fileToType = new Map<Id, String>();
    
        for (Id diseaseId : diseaseNames.keySet()) {
            String diseaseName = diseaseNames.get(diseaseId);
    
            ValAttachmentFile file = new ValAttachmentFile();
            file.name = diseaseName;
            file.title = diseaseName;
            file.subtitle = 'INFORME MÉDICO';
            file.body = 'Adjunta el informe médico relacionado con ';
            file.bodyStrong = diseaseName;
            file.bodyAfterStrong = '.';
            file.titleError = 'Error en informe médico de ' + diseaseName;
            file.bodyError = 'Revisa el informe médico de ' + diseaseName;
            file.strongBodyError = 'Error en informe médico de ' + diseaseName + ':';
            file.category = 'medico';
            file.fileVisible = true;
            file.diseaseDetailId = diseaseId;
    
            if (groupedDocs.containsKey(diseaseId)) {
                DocumentTypification__c doc = groupedDocs.get(diseaseId)[0]; // el más reciente
    
                file.documentTypificationId = doc.Id;
                file.fileNew = false;
                if (doc.Status__c == VALIDATED_STATUS_DOCUMENT_TYPIFICATION) {
                    file.fileValidated = true;
                } else if (doc.Status__c == PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION) {
                    file.fileInValidation = true;
                } else if (doc.Status__c == REJECTED_STATUS_DOCUMENT_TYPIFICATION) {
                    file.fileRejected = true;
                    file.rejectedReason = doc.RejectedReason__c;
                    file.rejectedReasonDescription = doc.RejectedReasonDescription__c;
                }
    
                fileToType.put(doc.Id, doc.Type__c);
            } else {
                file.fileNew = true;
            }
    
            result.add(file);
        }
    
        // 3. Añadir archivos
        return getAttachmentsFiles(fileToType, result);
    }

    @AuraEnabled
    public static List<ValAttachmentFile> getDocumentsForValoracion(Id valoracionId) {
        Valoracion__c val = [
            SELECT BuyerPersona__c, Regimen_SS__c, LaboralSituation__c, HasDependency__c, HasDisability__c, HasLifeInsurance__c, HasActiveContract__c, AccidentDate__c
            FROM Valoracion__c
            WHERE Id = :valoracionId
            LIMIT 1
        ];

        List<String> baseDocs = BUYER_PERSONA_DOCUMENTS.get(val.BuyerPersona__c);
        if (baseDocs == null) {
            throw new AuraHandledException('No hay configuración de documentos para el buyer persona: ' + val.BuyerPersona__c);
        }

        Map<Id, String> docMap = new Map<Id, String>();
        List<ValAttachmentFile> attachments = new List<ValAttachmentFile>();

        for (String docType : baseDocs) {
            attachments.addAll(getDocumentTypification(valoracionId, docType, docMap));
        }

        if (val.Regimen_SS__c != null && val.Regimen_SS__c.contains('Funcionario') && val.buyerpersona__c != 'persona_4' 
            && val.buyerpersona__c != 'persona_3') {
            attachments.addAll(getDocumentTypification(valoracionId, CERTIFICADO_SERVICIOS, docMap));
            attachments.addAll(getDocumentTypification(valoracionId, NOMBRAMIENTO, docMap));

        }
        if (val.Regimen_SS__c != null 
            && (val.Regimen_SS__c.contains('Régimen General') || val.Regimen_SS__c.contains('RETA')) 
            && val.buyerpersona__c != 'persona_4' 
            && val.buyerpersona__c != 'persona_3') {
            attachments.addAll(getDocumentTypification(valoracionId, VIDA_LABORAL, docMap));
            attachments.addAll(getDocumentTypification(valoracionId, BASES_COTIZACION, docMap));
            
        }
        if (val.LaboralSituation__c != null && String.isNotBlank(val.LaboralSituation__c)) {
            String tipo = val.LaboralSituation__c;
        
            if (tipo == 'Baja médica') {
                attachments.addAll(getDocumentTypification(valoracionId, PARTE_BAJA, docMap));
            }
            else if (tipo == 'Paro') {
                attachments.addAll(getDocumentTypification(valoracionId, RESOLUCION_PARO, docMap));
            }
        }
        
        if (val.Regimen_SS__c != null && val.Regimen_SS__c.contains('RETA')) {
            attachments.addAll(getDocumentTypification(valoracionId, IAE, docMap));

        }

        if (val.HasActiveContract__c == true) {
            attachments.addAll(getDocumentTypification(valoracionId, CONTRATO, docMap));
        }

        if (val.HasDependency__c == true) {
            attachments.addAll(getDocumentTypification(valoracionId, DEPENDENCIA, docMap));
        }
        
        if (val.HasDisability__c == true) {
            attachments.addAll(getDocumentTypification(valoracionId, DISCAPACIDAD, docMap));
        }
        
        if (val.HasLifeInsurance__c == true) {
            attachments.addAll(getDocumentTypification(valoracionId, SEGURO_VIDA, docMap));
        }
        // NÓMINAS PARA AT EN RGSS
        if (val.Regimen_SS__c != null && (val.Regimen_SS__c.contains('Régimen General') && val.AccidentDate__c != null)) {
            attachments.addAll(getDocumentTypification(valoracionId, NOMINA, docMap));
        }

        for (ValAttachmentFile file : attachments) {
            file.buyerPersona = val.BuyerPersona__c;
        }
    
        attachments.addAll(getAllDiseaseDocuments(valoracionId, val.BuyerPersona__c, docMap));

        Map<Id, String> mapCategory = new Map<Id, String>();
        for (DocumentTypification__c d : [SELECT Id, Category__c FROM DocumentTypification__c WHERE Valoracion__c = :valoracionId]) {
            mapCategory.put(d.Id, d.Category__c);
        }
        for (ValAttachmentFile file : attachments) {
            // Si el DocumentTypification existe y tiene categoría
            if (file.documentTypificationId != null && mapCategory.containsKey(file.documentTypificationId)) {
                file.category = mapCategory.get(file.documentTypificationId);
            }
            // Si aún no se ha subido (fileNew = true), o no se encontró en el map
            if (String.isBlank(file.category) && String.isBlank(file.diseaseDetailId)) {
                file.category = getCategoryForDocument(val.BuyerPersona__c, file.name);
            }
        }

                
        return getAttachmentsFiles(docMap, attachments);
    }

    // ✅ Categorías por defecto
    private static final Map<String, String> DEFAULT_DOCUMENT_CATEGORIES = new Map<String, String>{
        'DNI' => 'juridico',
        'Contrato de trabajo' => 'otros',
        'Vida Laboral' => 'juridico',
        'Bases de Cotización' => 'juridico',
        'Parte Baja' => 'otros',
        'Informe médico' => 'medico',
        'Nómina' => 'otros',
        'Certificado IAE' => 'otros'
    };

    // ✅ Personalización por Buyer Persona
    private static final Map<String, Map<String, String>> PERSONA_DOCUMENT_CATEGORIES = new Map<String, Map<String, String>>{
        'persona_3' => new Map<String, String>{
            'Resolución INSS' => 'juridico',
            'Informe ICAMS' => 'juridico'
        },
        'persona_4' => new Map<String, String>{
            'Resolución INSS' => 'juridico',
            'Informe ICAMS' => 'juridico',
            'Resolución inicial INSS IP' => 'juridico'
        },
        'persona_5' => new Map<String, String>{
            'Nómina' => 'juridico',
            'Contrato de trabajo' => 'juridico',
            'Carta de despido' => 'juridico',
            'Finiquito' => 'otros'
        },
        'persona_6' => new Map<String, String>{
            'Condiciones Particulares' => 'juridico',
            'Condiciones Generales' => 'juridico',
            'Cuestionario de salud' => 'juridico',
            'Certificado defunción' => 'otros',
            'Sentencia' => 'otros',
            'Resolución INSS' => 'otros'
        },
        'persona_8' => new Map<String, String>{
            'Resolución INSS' => 'juridico',
            'Informe ICAMS' => 'juridico'
        },
        'persona_9' => new Map<String, String>{
            'Resolución INSS' => 'juridico',
            'Informe ICAMS' => 'juridico',
            'Vida Laboral' => 'otros',
            'Bases de Cotización' => 'otros'
        },
        'persona_16' => new Map<String, String>{
            'Libro familia' => 'juridico',
            'Resolución INSS' => 'otros',
            'Sentencia' => 'otros'
        }
    
    };
    
    @AuraEnabled
    public static String getCategoryForDocument(String buyerPersona, String documentType) {
        if (PERSONA_DOCUMENT_CATEGORIES.containsKey(buyerPersona)) {
            Map<String, String> personaMap = PERSONA_DOCUMENT_CATEGORIES.get(buyerPersona);
            if (personaMap.containsKey(documentType)) {
                return personaMap.get(documentType);
            }
        }
        return DEFAULT_DOCUMENT_CATEGORIES.containsKey(documentType) 
            ? DEFAULT_DOCUMENT_CATEGORIES.get(documentType) 
            : 'otros';
    }

    private static List<ValAttachmentFile> getDocumentTypification(Id valoracionId, String docType, Map<Id, String> docMap) {
        List<DocumentTypification__c> docs = [
            SELECT Id, Status__c, RejectedReason__c, RejectedReasonDescription__c
            FROM DocumentTypification__c
            WHERE Valoracion__c = :valoracionId
            AND Type__c = :docType
            ORDER BY CreatedDate DESC LIMIT 1
        ];

        List<ValAttachmentFile> result = new List<ValAttachmentFile>();

        if (docs.isEmpty()) {
            ValAttachmentFile newFile = new ValAttachmentFile();
            newFile.name = docType;
            newFile.fileNew = true;
            newFile.fileVisible = true;
            setDocumentTexts(newFile, docType);
            result.add(newFile);
        } else {
            DocumentTypification__c doc = docs[0];
            ValAttachmentFile file = new ValAttachmentFile();
            file.name = docType;
            file.documentTypificationId = doc.Id;
            file.fileVisible = true;
            file.fileNew = false;
            if (doc.Status__c == 'Validado') file.fileValidated = true;
            if (doc.Status__c == 'Pendiente de validar') file.fileInValidation = true;
            if (doc.Status__c == 'Rechazado') {
                file.fileRejected = true;
                file.rejectedReason = doc.RejectedReason__c;
                file.rejectedReasonDescription = doc.RejectedReasonDescription__c;
            }
            setDocumentTexts(file, docType);
            docMap.put(doc.Id, docType);
            result.add(file);
        }

        return result;
    }

    private static List<ValAttachmentFile> getAttachmentsFiles(Map<Id, String> docMap, List<ValAttachmentFile> files) {
        List<Id> entityIds = new List<Id>(docMap.keySet()); // 👈 CONVERSIÓN CLAVE
        if (entityIds.isEmpty()) return files;
    
        List<ContentDocumentLink> links = [
            SELECT LinkedEntityId, ContentDocument.Title, ContentDocumentId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :entityIds
        ];
    
        for (ContentDocumentLink link : links) {
            for (ValAttachmentFile file : files) {
                if (file.documentTypificationId == link.LinkedEntityId) {
                    file.fileAttachmentName = link.ContentDocument.Title;
                    file.contentDocumentId = link.ContentDocumentId;
                }
            }
        }
        return files;
    }

    public static void setDocumentTexts(ValAttachmentFile file, String docType) {
        String baseName = String.isNotBlank(file.title) ? file.title : file.name;
    
        if (docType == 'DNI') {
            file.title = 'DNI (frontal)';
            file.subtitle = 'SEGURIDAD Y PRIVACIDAD';
            file.body = 'Por seguridad, para verificar tu propiedad sobre los datos proporcionados, necesitamos una ';
            file.bodyStrong = 'fotografía de tu DNI (parte frontal)';
            file.bodyAfterStrong = '.';
            file.titleError = 'Error en tu DNI';
            file.bodyError = 'Revisa tu DNI';
            file.strongBodyError = 'Error en el DNI:';
            file.link = '';
            file.linkText = '';
        } else if (docType == 'Vida Laboral') {
            file.title = 'Vida laboral';
            file.subtitle = 'REQUISITOS DE COTIZACIÓN';
            file.body = 'Para valorar si cumples los requisitos de cotización para una Incapacidad Permanente, necesitamos tu ';
            file.bodyStrong = 'informe de vida laboral';
            file.bodyAfterStrong = '.';
            file.titleError = 'Error en tu vida laboral';
            file.bodyError = 'Revisa tu vida laboral';
            file.strongBodyError = 'Error en tu vida laboral:';
            file.link = 'https://portal.seg-social.gob.es/wps/portal/importass/importass/Categorias/Vida+laboral+e+informes/Informes+sobre+tu+situacion+laboral/Informe+de+tu+vida+laboral';
            file.linkText = 'Puedes descargarla aquí';
        } else if (docType == 'Bases de Cotización') {
            file.title = 'Bases de cotización';
            file.subtitle = 'CÁLCULO DE PENSIÓN';
            file.body = 'Para poder calcular la cuantía de tu pensión necesitamos que adjuntes tus ';
            file.bodyStrong = 'bases de cotización.';
            file.bodyAfterStrong = '';
            file.titleError = 'Error en tus bases de cotización';
            file.bodyError = 'Revisa tus bases de cotización';
            file.strongBodyError = 'Error en tus bases de cotización:';
            file.link = 'https://portal.seg-social.gob.es/wps/portal/importass/importass/Categorias/Vida+laboral+e+informes/Informes+de+tus+cotizaciones/Informe+de+bases+de+cotizacion';
            file.linkText = 'Puedes descargarlas aquí';
        } else if (docType == 'Parte de Baja') {
            file.title = 'Parte de baja';
            file.subtitle = 'REQUISITOS Y SITUACIÓN LABORAL';
            file.body = 'Para valorar tu situación actual necesitamos que adjuntes tu ';
            file.bodyStrong = 'parte de baja médica.';
            file.bodyAfterStrong = '';
            file.titleError = 'Error en tu parte de baja';
            file.bodyError = 'Revisa tu parte de baja';
            file.strongBodyError = 'Error en tu parte de baja:';
            file.link = '';
            file.linkText = '';
        } else if (docType == 'Informe médico') {
            file.title = baseName;
            file.subtitle = 'INFORMACIÓN MÉDICA';
            file.body = 'Adjunta el informe médico relacionado con ';
            file.bodyStrong = baseName;
            file.bodyAfterStrong = '.';
            file.titleError = 'Error en informe médico de ' + baseName;
            file.bodyError = 'Revisa el informe médico de ' + baseName;
            file.strongBodyError = 'Error en informe médico de ' + baseName + ':';
            file.link = '';
            file.linkText = '';
        } else {
            // Por defecto para cualquier otro tipo
            file.title = docType;
            file.subtitle = 'DOCUMENTACIÓN ADICIONAL';
            file.body = 'Para una valoración completa de tu caso, adjunta tu ';
            file.bodyStrong = docType;
            file.bodyAfterStrong = '.';
            file.titleError = 'Error en tu ' + docType;
            file.bodyError = 'Revisa tu ' + docType;
            file.strongBodyError = 'Error en tu ' + docType + ':';
            file.link = '';
            file.linkText = '';
        }
    }    
}