public without sharing class ValAttachmentCardHelper {

    public static ValAttachmentFile createDocumentTypification(
    String fileName,
    String fileContent,
    String strWrapper,
    Id recordId,
    String docType,
    Id diseaseDetailId
) {
    // ✅ Si es enfermedad, ajustamos el tipo desde el inicio
    if (diseaseDetailId != null) {
        docType = 'Informe médico';
    }

    List<Valoracion__c> lstVal = getValoration(recordId);
    if (lstVal.isEmpty()) {
        throw new AuraHandledException('No se ha encontrado ninguna Valoracion__c para el ID: ' + recordId);
    }

    Valoracion__c valoracion = lstVal[0];

    String nombreCompleto = '';
    if (valoracion.Opportunity__r != null && valoracion.Opportunity__r.Account != null) {
        nombreCompleto = valoracion.Opportunity__r.Account.FirstName + ' ' + valoracion.Opportunity__r.Account.LastName;
    }

    DocumentTypification__c doc = new DocumentTypification__c();
    doc.Type__c = docType;
    doc.Name = nombreCompleto + ' - ' + docType;
    doc.Account__c = valoracion.Opportunity__r.AccountId;
    doc.Status__c = ValDocumentsHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION;
    doc.Valoracion__c = recordId;

    if (diseaseDetailId != null) {
        doc.DiseaseDetail__c = diseaseDetailId;
        doc.Category__c = 'medico'; // ✅ Seteo correcto de categoría
    }

    // upsert doc;
    insert doc;

    addContentDocument(fileName, fileContent, doc.Id);

    Map<String, Object> rawWrapper = (Map<String, Object>) JSON.deserializeUntyped(strWrapper);
    ValAttachmentFile wrapper = new ValAttachmentFile();
    wrapper.name = (String) rawWrapper.get('name');
    wrapper.fileVisible = (Boolean) rawWrapper.get('fileVisible');
    wrapper.fileNew = false;
    wrapper.fileRejected = false;
    wrapper.fileInValidation = true;
    wrapper.fileValidated = (Boolean) rawWrapper.get('fileValidated');
    wrapper.fileAttachmentName = (String) rawWrapper.get('fileAttachmentName');
    wrapper.documentTypificationId = doc.Id;
    wrapper.rejectedReason = (String) rawWrapper.get('rejectedReason');
    wrapper.rejectedReasonDescription = (String) rawWrapper.get('rejectedReasonDescription');

    ValDocumentsHelper.setDocumentTexts(wrapper, docType);

    return wrapper;
}

    public static List<ValAttachmentFile> createMultipleDocumentsTypification(String fileAttachment, Id recordId, String docType) {
        List<Valoracion__c> lstVal = getValoration(recordId);
        List<DocumentTypification> lstDocTypification = (List<DocumentTypification>) JSON.deserialize(fileAttachment, List<DocumentTypification>.class);
        List<ValAttachmentFile> wrapper = new List<ValAttachmentFile>();
        List<DocumentTypification__c> lstDocumentTypification = new List<DocumentTypification__c>();

        for (DocumentTypification docRecord : lstDocTypification) {
            DocumentTypification__c doc = new DocumentTypification__c();
            
            // 👇 Si tiene enfermedad, es Informe médico y categoría médico
            if (String.isNotBlank(docRecord.diseaseDetailId)) {
                doc.Type__c = 'Informe médico';
                doc.DiseaseDetail__c = docRecord.diseaseDetailId;
                doc.Category__c = 'medico';
            } else {
                doc.Type__c = docType;
                doc.Category__c = docRecord.category; // Solo si no es médico, porque médico lo forzamos
            }
        
            String nameSuffix = docRecord.fileName.contains('.') 
                ? docRecord.fileName.left(docRecord.fileName.lastIndexOf('.')) 
                : docRecord.fileName;
        
            doc.Name = lstVal[0].Opportunity__r.Account.FirstName + ' ' + lstVal[0].Opportunity__r.Account.LastName + ' - ' + nameSuffix;
            doc.Account__c = lstVal[0].Opportunity__r.AccountId;
            doc.Status__c = ValDocumentsHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION;
            doc.Valoracion__c = recordId;
        
            lstDocumentTypification.add(doc);
        
            ValAttachmentFile wrapperFile = new ValAttachmentFile();
            wrapperFile.fileNew = false;
            wrapperFile.fileRejected = false;
            wrapperFile.fileInValidation = true;
            wrapper.add(wrapperFile);
        }

        upsert lstDocumentTypification;

        for (Integer i = 0; i < lstDocumentTypification.size(); i++) {
            lstDocTypification[i].id = lstDocumentTypification[i].Id;
        }

        addMultipleContentDocument(lstDocTypification, lstVal[0].Id);
        return wrapper;
    }

    public static List<ValAttachmentFile> getDocumentTypification(String recordId, String docType) {
        List<DocumentTypification__c> wrapperDoc;
    
        // 👇 Diferenciamos según tipo de documento
        if (docType == 'Informe médico') {
            wrapperDoc = [
                SELECT Id, Status__c, RejectedReason__c, RejectedReasonDescription__c
                FROM DocumentTypification__c
                WHERE DiseaseDetail__c = :recordId AND Type__c = :docType
                ORDER BY LastModifiedDate DESC // En ascendente el bucket muestra el documento rechazado
            ];
        } else {
            wrapperDoc = [
                SELECT Id, Status__c, RejectedReason__c, RejectedReasonDescription__c
                FROM DocumentTypification__c
                WHERE Valoracion__c = :recordId AND Type__c = :docType
                ORDER BY LastModifiedDate DESC // En ascendente el bucket muestra el documento rechazado
            ];
        }
    
        String provincia = null;
        Boolean isCatalunya = false;
    
        if (docType != 'Informe médico' && docType == 'Informe síntesis / Dictamen ICAMS (CAT)') {
            List<Valoracion__c> lstVal = [
                SELECT Opportunity__r.Account.Province__pc
                FROM Valoracion__c
                WHERE Id = :recordId
                LIMIT 1
            ];
            if (!lstVal.isEmpty()) {
                Valoracion__c val = lstVal[0];
                provincia = val.Opportunity__r.Account.Province__pc;
                isCatalunya = provincia == '08' || provincia == '43' || provincia == '25' || provincia == '17';
            }
        }
    
        Map<Id, String> mapDocumentsWithDocumentType = new Map<Id, String>();
        List<ValAttachmentFile> lstAttachmentFiles = new List<ValAttachmentFile>();
    
        if (wrapperDoc.isEmpty()) {
            ValAttachmentFile wrapperFile = new ValAttachmentFile();
            wrapperFile.name = docType;
            wrapperFile.fileVisible = true;
            wrapperFile.fileNew = true;
    
            // ✅ Aplicar textos dinámicos desde helper
            ValDocumentsHelper.setDocumentTexts(wrapperFile, docType);
    
            // Ajustes adicionales si ICAMS
            if (docType == 'Informe síntesis / Dictamen ICAMS (CAT)') {
                wrapperFile.title = isCatalunya ? 'Dictamen ICAMS' : 'Informe de síntesis';
                wrapperFile.subtitle = isCatalunya ? 'Necesitamos el dictamen del ICAMS' : 'Necesitamos el informe de síntesis';
            }
    
            lstAttachmentFiles.add(wrapperFile);
    
        } else {
            for (DocumentTypification__c doc : wrapperDoc) {
                ValAttachmentFile wrapperFile = new ValAttachmentFile();
                wrapperFile.name = docType;
                wrapperFile.fileVisible = true;
                wrapperFile.fileNew = false;
                wrapperFile.documentTypificationId = doc.Id;
    
                // ✅ Aplicar textos desde helper
                ValDocumentsHelper.setDocumentTexts(wrapperFile, docType);
    
                if (docType == 'Informe síntesis / Dictamen ICAMS (CAT)') {
                    wrapperFile.title = isCatalunya ? 'Dictamen ICAMS' : 'Informe de síntesis';
                    wrapperFile.subtitle = isCatalunya ? 'Necesitamos el dictamen del ICAMS' : 'Necesitamos el informe de síntesis';
                }
    
                // Estado del documento
                if (doc.Status__c == ValDocumentsHelper.REJECTED_STATUS_DOCUMENT_TYPIFICATION) {
                    wrapperFile.fileRejected = true;
                    mapDocumentsWithDocumentType.put(doc.Id, docType);
                } else if (doc.Status__c == ValDocumentsHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION) {
                    wrapperFile.fileInValidation = true;
                    mapDocumentsWithDocumentType.put(doc.Id, docType);
                } else if (doc.Status__c == ValDocumentsHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION) {
                    wrapperFile.fileValidated = true;
                    mapDocumentsWithDocumentType.put(doc.Id, docType);
                }
    
                wrapperFile.rejectedReason = doc.RejectedReason__c;
                wrapperFile.rejectedReasonDescription = doc.RejectedReasonDescription__c;
    
                lstAttachmentFiles.add(wrapperFile);
            }
        }
    
        // Añadir metadatos de ContentDocument si aplica
        if (!mapDocumentsWithDocumentType.isEmpty()) {
            lstAttachmentFiles = getAttachmentsFiles(mapDocumentsWithDocumentType, lstAttachmentFiles);
        }
    
        return lstAttachmentFiles;
    }

    @TestVisible
    private static List<ValAttachmentFile> getAttachmentsFiles(Map<Id, String> docMap, List<ValAttachmentFile> files) {
        List<Id> entityIds = new List<Id>(docMap.keySet());
    
        if (entityIds.isEmpty()) {
            System.debug('🔴 docMap.keySet() está vacío, devolviendo sin hacer query');
            return files;
        }
    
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

    public static List<ValAttachmentFile> getAllDiseaseDocuments(Id valoracionId) {
        // 1. Enfermedades asociadas a la valoración
        List<DiseaseDetail__c> diseaseDetails = [
            SELECT Id, Name
            FROM DiseaseDetail__c
            WHERE Valoracion__c = :valoracionId
        ];
    
        Map<Id, String> diseaseNames = new Map<Id, String>();
        for (DiseaseDetail__c d : diseaseDetails) {
            diseaseNames.put(d.Id, d.Name);
        }
    
        // 2. Documentos relacionados con esas enfermedades
        List<DocumentTypification__c> docs = [
                SELECT Id, Status__c, RejectedReason__c, RejectedReasonDescription__c, 
                    DiseaseDetail__c, Type__c, ReportType__c
                FROM DocumentTypification__c
                WHERE DiseaseDetail__c IN :diseaseNames.keySet()
                AND Type__c = 'Informe médico'
                ORDER BY LastModifiedDate DESC
            ];
    
        // 3. Agrupamos documentos por enfermedad
        Map<Id, List<DocumentTypification__c>> docsByDisease = new Map<Id, List<DocumentTypification__c>>();
        for (DocumentTypification__c doc : docs) {
            if (!docsByDisease.containsKey(doc.DiseaseDetail__c)) {
                docsByDisease.put(doc.DiseaseDetail__c, new List<DocumentTypification__c>());
            }
            docsByDisease.get(doc.DiseaseDetail__c).add(doc);
        }
    
        // 4. Construimos la lista final (UNO POR CADA DOCUMENTO ENCONTRADO)
        List<ValAttachmentFile> result = new List<ValAttachmentFile>();
        Map<Id, String> docMap = new Map<Id, String>();

        for (DocumentTypification__c doc : docs) {
            ValAttachmentFile file = new ValAttachmentFile();
            file.name = diseaseNames.get(doc.DiseaseDetail__c);
            file.diseaseDetailId = doc.DiseaseDetail__c;
            file.fileVisible = true;
            file.fileNew = false;
            file.category = 'medico';
            file.documentTypificationId = doc.Id;

            // Estado
            if (doc.Status__c == ValDocumentsHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION) {
                file.fileValidated = true;
            } else if (doc.Status__c == ValDocumentsHelper.PENDING_VALIDATION_STATUS_DOCUMENT_TYPIFICATION) {
                file.fileInValidation = true;
            } else if (doc.Status__c == ValDocumentsHelper.REJECTED_STATUS_DOCUMENT_TYPIFICATION) {
                file.fileRejected = true;
                file.rejectedReason = doc.RejectedReason__c;
                file.rejectedReasonDescription = doc.RejectedReasonDescription__c;
            }

            ValDocumentsHelper.setDocumentTexts(file, 'Informe médico');

            docMap.put(doc.Id, doc.Type__c);
            result.add(file);
        }    
                return getAttachmentsFiles(docMap, result);
            }
    
    
    private static List<Valoracion__c> getValoration(Id recordId) {
        return [
            SELECT Id, Stage__c, BuyerPersona__c, Opportunity__r.AccountId, Regimen_SS__c,
                   Opportunity__r.Account.WorkSituation__pc, Opportunity__r.Account.FirstName, Opportunity__r.Account.LastName
            FROM Valoracion__c
            WHERE Id = :recordId
            LIMIT 1
        ];
    }

    private static string addContentDocument(String fileName, String fileContent, String documentId) {
        List<Network> net = [SELECT Id FROM Network WHERE Name = 'Campmany valoraciones'];

        ContentVersion contVersion = new ContentVersion();
        Blob contentText = EncodingUtil.base64Decode(fileContent);
        contVersion.VersionData = contentText;
        contVersion.Title = fileName;
        contVersion.PathOnClient = fileName;
        contVersion.NetworkId = net[0].Id;
        insert contVersion;

        ContentDocumentLink docLink = new ContentDocumentLink();
        docLink.LinkedEntityId = documentId;
        docLink.Visibility = 'AllUsers';
        docLink.ContentDocumentId = [
            SELECT ContentDocumentId FROM ContentVersion WHERE Id = :contVersion.Id
        ].ContentDocumentId;
        insert docLink;

        return docLink.ContentDocumentId;
    }

    private static void addMultipleContentDocument(List<DocumentTypification> docTypification, String valoracionId) {
        List<Network> net = [SELECT Id FROM Network WHERE Name = 'Campmany valoraciones'];
        List<ContentVersion> insertContentVersion = new List<ContentVersion>();

        for (DocumentTypification doc : docTypification) {
            ContentVersion contVersion = new ContentVersion();
            Blob contentText = EncodingUtil.base64Decode(doc.fileContent);
            contVersion.VersionData = contentText;
            contVersion.Title = doc.fileName;
            contVersion.PathOnClient = doc.fileName;
            contVersion.NetworkId = net[0].Id;
            insertContentVersion.add(contVersion);
        }
        insert insertContentVersion;

        Map<Id, Id> mapDocumentTypeByDocument = new Map<Id, Id>();
        for (Integer i = 0; i < insertContentVersion.size(); i++) {
            mapDocumentTypeByDocument.put(insertContentVersion[i].Id, docTypification[i].id);
        }

        List<ContentDocumentLink> lstDocLinks = new List<ContentDocumentLink>();
        for (ContentVersion contentDoc : [
            SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :mapDocumentTypeByDocument.keySet()
        ]) {
            ContentDocumentLink docLink = new ContentDocumentLink();
            docLink.LinkedEntityId = mapDocumentTypeByDocument.get(contentDoc.Id);
            docLink.Visibility = 'AllUsers';
            docLink.ContentDocumentId = contentDoc.ContentDocumentId;
            lstDocLinks.add(docLink);
        }
        insert lstDocLinks;
    }

    public class DocumentTypification {
        @AuraEnabled public String id;
        @AuraEnabled public String fileName;
        @AuraEnabled public String fileContent;
        @AuraEnabled public Id diseaseDetailId;
        @AuraEnabled public String category;        
        @AuraEnabled public String buyerPersona;    
    
    }
    /* public static List<ValAttachmentFile> getDiseaseDocuments(Id valoracionId, Map<Id, String> docMap) {
        List<DiseaseDetail__c> diseases = [
            SELECT Id, Name
            FROM DiseaseDetail__c
            WHERE Valoracion__c = :valoracionId
        ];
    
        List<ValAttachmentFile> result = new List<ValAttachmentFile>();
    
        for (DiseaseDetail__c disease : diseases) {
            ValAttachmentFile file = new ValAttachmentFile();
            file.name = disease.Name;
            file.documentTypificationId = disease.Id; // Aquí usaremos DiseaseDetail como LinkedEntityId
            file.fileVisible = true;
            file.fileNew = true; // al principio no hay documento
            file.diseaseDetailId = disease.Id;
            file.title = disease.Name;
            file.subtitle = 'INFORME MÉDICO';
            file.body = 'Adjunta el informe médico relacionado con ';
            file.bodyStrong = disease.Name;
            file.bodyAfterStrong = '.';
            file.titleError = 'Error en informe médico de ' + disease.Name;
            file.bodyError = 'Revisa el informe médico de ' + disease.Name;
            file.strongBodyError = 'Error en informe médico de ' + disease.Name + ':';
            file.category = 'medico';
    
            result.add(file);
            docMap.put(disease.Id, disease.Name);
        }
    
        return result;
    } */
    public static ValAttachmentFile createDocumentTypification(
        String fileName,
        String fileContent,
        String strWrapper,
        Id recordId,
        String docType
    ) {
    return createDocumentTypification(fileName, fileContent, strWrapper, recordId, docType, null);
    }   
}