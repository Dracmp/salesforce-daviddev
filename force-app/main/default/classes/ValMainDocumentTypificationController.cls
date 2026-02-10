public without sharing class ValMainDocumentTypificationController {

    private static final String VALIDATED_DOCUMENT_STATUS = 'Validado';
    private static final String REJECTED_DOCUMENT_STATUS = 'Rechazado';
    private static final String PENDING_DOCUMENT_STATUS = 'Pendiente de validar';


    private static final String MEDICAL_REPORT_DOCUMENT_TYPE = 'Informe médico';

    @AuraEnabled
    public static String getBuyerPersona(Id valoracionId) {
        Valoracion__c val = [SELECT BuyerPersona__c FROM Valoracion__c WHERE Id = :valoracionId LIMIT 1];
        return val.BuyerPersona__c;
    }

    @AuraEnabled
    public static List<sObject> getRecordById(List<String> recordIds ,String objectName, List<String> objectFields){
        return Database.query('SELECT '+ String.join(objectFields, ',') +' FROM '+ objectName +' WHERE Id IN (\''+ String.join(recordIds, ',') +'\')');
    }

    @AuraEnabled
    public static Date returnEndDate(String doc, String notificationDate){
        DocInfo docObj = (DocInfo)JSON.deserializeStrict(doc, DocInfo.class);
        List<Valoracion__c> lstVals = [SELECT Opportunity__r.Account.ComunidadAutonoma__pc FROM Valoracion__c WHERE Id = :docObj.valoracionId LIMIT 1];
        return WorkingDaysService.addWorkingDays(lstVals[0].Opportunity__r.Account.ComunidadAutonoma__pc, Date.valueOf(notificationDate), 30);
    }

    @AuraEnabled
    public static String getObjectType(String recordId) {

        if(recordId.startsWith(Schema.getGlobalDescribe().get('Valoracion__c').getDescribe().getKeyPrefix())) {
            return 'Valoracion';

        } else if (recordId.startsWith(Schema.getGlobalDescribe().get('Account').getDescribe().getKeyPrefix())) {
            return 'Account';

        } else {
            return null;
        }
    }

    @AuraEnabled
    public static List<ClientWrapper> getFilteredDocuments(String recordId, String mode){
        
        if(mode == 'Valoracion') {
            return new List<ClientWrapper> { getValoraciones(recordId, PENDING_DOCUMENT_STATUS) };

        } else if (mode == 'Account') {
            return new List<ClientWrapper> { getAccount(recordId, PENDING_DOCUMENT_STATUS) };

        } else {
            return null;
        }
    }

    @AuraEnabled
    public static List<ClientWrapper> getValidatedDocuments(String recordId, String mode){
        if(mode == 'Valoracion') {
            return new List<ClientWrapper> { getValoraciones(recordId, VALIDATED_DOCUMENT_STATUS) };

        } else if (mode == 'Account') {
            return new List<ClientWrapper> { getAccount(recordId, VALIDATED_DOCUMENT_STATUS) };

        } else {
            return null;
        }
    }

    @AuraEnabled
    public static List<ClientWrapper> getAllPendingDocuments(){
        Map<Id, Id> relRecordWithAccountMap = new Map<Id, Id>();
        List<DocInfo> documentList = new List<DocInfo>();
        
        

            List<Valoracion__c> valoracionesWithPendingDocs = [
                SELECT Id, Name, OwnerId, Owner.Name, Opportunity__r.AccountId, Opportunity__r.Account.Id, Opportunity__r.Account.Name, 
                Opportunity__r.Account.FirstName, Opportunity__r.Account.LastName, Opportunity__r.Account.DNI__pc, Opportunity__r.Account.PersonBirthdate,
                Opportunity__r.Account.PersonEmail, Opportunity__r.Account.Phone, Opportunity__r.Account.OwnerId, Opportunity__r.Account.Owner.Name
                FROM Valoracion__c
                WHERE Opportunity__r.AccountId != null
                      AND Id IN (
                          SELECT Valoracion__c 
                          FROM DocumentTypification__c 
                          WHERE Status__c = :PENDING_DOCUMENT_STATUS
                      )
            ];
        Map<Id, Valoracion__c> mapValoraciones = new Map<Id, Valoracion__c>(valoracionesWithPendingDocs);

        Map<Id, Account> mapAccounts = new Map<Id, Account>();
        for(Valoracion__c val : mapValoraciones.values()) {
            relRecordWithAccountMap.put(val.Id, val.Opportunity__r.AccountId);
            mapAccounts.put(val.Opportunity__r.AccountId, val.Opportunity__r.Account);
        }

        Map<Id, List<DiseaseDetail__c>> mapAccountDiseases = new Map<Id, List<DiseaseDetail__c>>();
        for(DiseaseDetail__c disease : [SELECT Id, Disease__r.Name, Account__c FROM DiseaseDetail__c WHERE Valoracion__c IN :mapValoraciones.keySet()]) {
            List<DiseaseDetail__c> lstDisease = mapAccountDiseases.get(disease.Account__c) != null ? mapAccountDiseases.get(disease.Account__c) : new List<DiseaseDetail__c>();
            lstDisease.add(disease);
            mapAccountDiseases.put(disease.Account__c, lstDisease);
        }

        Map<Id, List<LaborSituationDetail__c>> mapAccountLaboralSituation = new Map<Id, List<LaborSituationDetail__c>>();
        for(LaborSituationDetail__c laboralSituation : [SELECT Id, Name, Cliente__c FROM LaborSituationDetail__c WHERE Valoracion__c IN :mapValoraciones.keySet()]) {
            List<LaborSituationDetail__c> lstLaboralSituation = mapAccountLaboralSituation.get(laboralSituation.Cliente__c) != null ? mapAccountLaboralSituation.get(laboralSituation.Cliente__c) : new List<LaborSituationDetail__c>();
            lstLaboralSituation.add(laboralSituation);
            mapAccountLaboralSituation.put(laboralSituation.Cliente__c, lstLaboralSituation);
        }

        Map<Id, DocumentTypification__c> mapTypifications = new Map<Id, DocumentTypification__c> ([SELECT Id, Name, Status__c, Type__c, Valoracion__c, Valoracion__r.Name, DiseaseDetail__c, 
            DiseaseDetail__r.Disease__r.Name, RejectedReason__c, Valoracion__r.Opportunity__r.AccountId FROM DocumentTypification__c WHERE Valoracion__c IN :mapValoraciones.keySet() AND Status__c = :PENDING_DOCUMENT_STATUS]);

        if(mapTypifications.size() > 0) {
            
            //Se busca los documentos relacionados con esas valoraciones
            List<ContentDocumentLink> cdlClientList = [SELECT Id, LinkedEntityId, ContentDocumentId, IsDeleted, SystemModstamp, ShareType, Visibility, ContentDocument.FileExtension, ContentDocument.FileType
                FROM ContentDocumentLink WHERE LinkedEntityId IN :mapTypifications.keySet()];
            System.debug(cdlClientList.size());
            //Se crea y rellena un mapa donde se gurada el Id de la tipificación con el Id de su documento
            Map<Id, Id> docTypMap = new Map<Id, Id>();
            for (ContentDocumentLink cdl : cdlClientList) {
                docTypMap.put(cdl.LinkedEntityId, cdl.ContentDocumentId);
            }

            List<ContentVersion> cvList = [SELECT Id, Title, ContentDocumentId, CreatedDate, CreatedById, FileExtension, ContentDocument.CreatedById
                FROM ContentVersion WHERE ContentDocumentId IN :docTypMap.values()];

            //Se crea y rellena un mapa donde se gurada el Id del documento con el ContentVersion relacionado
            Map<Id, ContentVersion> contVerMap = new Map<Id, ContentVersion>();
            for (ContentVersion cv : cvList) {
                contVerMap.put(cv.ContentDocumentId, cv);
            }

            for (DocumentTypification__c docType : mapTypifications.values()) {
                ContentVersion cv = contVerMap.get(docTypMap.get(docType.Id));

                if(cv != null){
                    DocInfo doc = new DocInfo();
                    doc.url                 = '/sfc/servlet.shepherd/document/download/' + cv.ContentDocumentId;
                    doc.extension           = cv.FileExtension;
                    doc.title               = cv.Title;
                    doc.id                  = cv.Id;
                    doc.contentDocumentId   = cv.ContentDocumentId;
                    doc.ownerId             = cv.CreatedById;
                    doc.linkentityId        = docType.Valoracion__r.Opportunity__r.AccountId;
                    doc.createdDate         = cv.CreatedDate.format('yyyy-MM-dd');
                    doc.name                = docType.Name;
                    doc.type                = docType.Type__c;
                    doc.docTypeId           = docType.Id;
                    doc.docTypeUrl          = '/'+docType.Id;
                    doc.valoracionName      = docType.Valoracion__r.Name;
                    doc.valoracionId        = docType.Valoracion__c;
                    doc.diseaseDetailId     = docType.DiseaseDetail__c;
                    doc.diseaseDetailName   = docType.DiseaseDetail__r.Disease__r.Name;
                    doc.isEmailDoc          = false;
                    doc.rejectedReason      = docType.RejectedReason__c;
                    documentList.add(doc);
                }
            }

        }
        //Me traigo todos los Emails del cliente
        Map<Id, EmailMessage> emList = new Map<Id, EmailMessage>([
            SELECT Id, Parent.AccountId 
            FROM EmailMessage 
            WHERE ParentId IN (SELECT  Id FROM Case WHERE AccountId IN :mapAccounts.keySet())
        ]);

        for (EmailMessage em : emList.values()) {
            relRecordWithAccountMap.put(em.Id, em.Parent.AccountId);
        }
        // if(emList.size() > 0){
            
            //Se busca los documentos relacionados con los emails
            List<ContentDocumentLink> cdlEmailList = [ SELECT Id, LinkedEntityId, ContentDocumentId, IsDeleted, SystemModstamp, ShareType, Visibility, ContentDocument.FileExtension, ContentDocument.FileType
                                        FROM ContentDocumentLink
                                        WHERE (LinkedEntityId IN :emList.keySet() OR LinkedEntityId IN :mapValoraciones.keySet() OR LinkedEntityId IN :mapAccounts.keySet()) AND ContentDocument.FileType != 'SNOTE'
                                        ];
            System.debug(mapValoraciones.keySet());
            System.debug(mapAccounts.keySet());
            System.debug(cdlEmailList.size());
            //Se crea y rellena un mapa donde se gurada el Id de la tipificación con el Id de su documento
            Map<Id, ID> documentSetId = new Map<Id, Id>();
            for (ContentDocumentLink cdl : cdlEmailList) {
                documentSetId.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
            }

            List<ContentVersion> cvEmailList = [SELECT Id, Title, ContentDocumentId, CreatedDate, CreatedById, FileExtension, ContentDocument.CreatedById
                                FROM ContentVersion WHERE ContentDocumentId IN :documentSetId.keySet() AND Processed__c = false];
            
            System.debug(cvEmailList.size());
            for (ContentVersion cv : cvEmailList) {
                DocInfo doc = new DocInfo();
                doc.url                 = '/sfc/servlet.shepherd/document/download/' + cv.ContentDocumentId;
                doc.extension           = cv.FileExtension;
                doc.title               = cv.Title;
                doc.id                  = cv.Id;
                doc.contentDocumentId   = cv.ContentDocumentId;
                doc.linkentityId        = documentSetId.get(cv.ContentDocumentId);
                doc.ownerId             = cv.CreatedById;
                doc.createdDate         = cv.CreatedDate.format('dd/MM/yyyy HH:mm:ss');
                doc.valoracionName      = mapValoraciones.get(documentSetId.get(cv.ContentDocumentId)) != null ? mapValoraciones.get(documentSetId.get(cv.ContentDocumentId)).Name : null;
                doc.valoracionId        = mapValoraciones.get(documentSetId.get(cv.ContentDocumentId)) != null ? mapValoraciones.get(documentSetId.get(cv.ContentDocumentId)).Id : null;
                doc.isEmailDoc          = true;
                documentList.add(doc);
            }
        // }

        
        Map<Id, ClientWrapper> mapClients = new Map<Id, ClientWrapper>();
        for(Account acct : mapAccounts.values()) {
            ClientWrapper client = new ClientWrapper();
            client.clientId = acct.Id;
            client.FirstName = acct.FirstName;
            client.LastName = acct.LastName;
            client.Name = acct.Name;
            client.DNI = acct.DNI__pc;
            client.PersonEmail = acct.PersonEmail;
            client.PersonBirthdate = acct.PersonBirthdate;
            client.Phone = acct.Phone;
            client.OwnerName = acct.Owner.Name;
            client.OwnerId = acct.OwnerId;
            client.diseaseList = mapAccountDiseases.get(acct.Id);
            client.laboralSituationList = mapAccountLaboralSituation.get(acct.Id);

            mapClients.put(acct.Id, client);

            //Rellenamos todas las valoraciones por cliente
            for(Valoracion__c val : mapValoraciones.values()) {
                if(acct.Id == val.Opportunity__r.AccountId){
                    client.valorationList.add(val);
                }
            }
        }

        System.debug(documentList.size());
        for(ClientWrapper cw : mapClients.values()) {
            for(DocInfo doc : documentList) {
                if(/*mapValoraciones.get(doc.valoracionId) != null && mapValoraciones.get(doc.valoracionId).Opportunity__r.AccountId == cw.clientId*/
                cw.clientId == relRecordWithAccountMap.get(doc.linkentityId) ||
                cw.clientId == doc.linkentityId) 
                {
                    cw.documentList.add(doc);
                }
            }
        }

        return mapClients.values();
    }


    @AuraEnabled
    public static List<ClientWrapper> getRejectedDocuments(String recordId, String mode){
        if(mode == 'Valoracion') {
            return new List<ClientWrapper> { getValoraciones(recordId, REJECTED_DOCUMENT_STATUS) };

        } else if (mode == 'Account') {
            return new List<ClientWrapper> { getAccount(recordId, REJECTED_DOCUMENT_STATUS) };

        } else {
            return null;
        }
    }

    @AuraEnabled
    public static Id createTypification(String client, String doc){
        DocInfo docObj = (DocInfo)JSON.deserializeStrict(doc, DocInfo.class);
        ClientWrapper clientObj = (ClientWrapper)JSON.deserializeStrict(client, ClientWrapper.class);

        // sendInfoHeroku(docObj, clientObj);

        //Se rellena la info basica del DocumentTypification__c
        DocumentTypification__c docTyp = new DocumentTypification__c();
        docTyp.Id               =   docObj.docTypeId;
        docTyp.Name             =   clientObj.FirstName + ' ' + clientObj.LastName + ' - ' + docObj.type;
        docTyp.Status__c        =   'Validado';
        docTyp.Valoracion__c    =   docObj.valoracionId;
        docTyp.Account__c       =   clientObj.clientId;
        docTyp.Type__c          =   docObj.type;

        if (docObj.type == 'DNI') {
            createDNITypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Informe médico') {
            createInformeMedicoTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Certificado IAE') {
            createCertificadoIAETypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Contrato de trabajo') {
            createContratoTrabajoTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Resolución Paro') {
            createResolucionParoTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Parte Baja') {
            createParteBajaTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'IMS/dictamen') {
            createIMSTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Carta de despido') {
            createCartaDespidoTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Finiquito') {
            createFiniquitoTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Condiciones Particulares') {
            createCondicionesParticularesTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Condiciones Generales') {
            createCondicionesGeneralesTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Cuestionario de salud') {
            createCuestionarioSaludTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Informe Demandante Empleo') {
            createInformeEmpleoTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Resolución discapacidad') {
            createGradoDiscapacidadTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Resolución dependencia') {
            createDependenciaTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Certificado Servicios Prestados') {
            createServiciosPrestadosTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Nombramiento') {
            createNombramientoTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Nómina') {
            createNominaTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Certificado de defunción') {
            createCertificadoDefuncionTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Libro de familia') {
            createLibrofamiliaTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Vida Laboral' || docObj.type == 'Documentos VL') {
            createVidaLaboralTypification(docTyp, docObj, clientObj);
        }

        if(docObj.type == 'Bases de Cotización' || docObj.type == 'Documentos BC') {
            createBaseCotizacionTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Resolución inicial INSS IP' || docObj.type == 'Resolución INSS') {
            createINSSResolution(docTyp, docObj, clientObj);
        }

        if(docObj.type == 'Sentencia') {
            createSentencia(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Seguro de vida') {
            createSeguroDeVidaTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Informe síntesis / Dictamen ICAMS (CAT)') {
            createInformeSintesisTypification(docTyp, docObj, clientObj);
        }

        if (docObj.type == 'Recargo de prestaciones') {
            createRecargoPrestacionesTypification(docTyp, docObj, clientObj);
        }

        upsert docTyp;

        //Borro la relacion de los documentos con su email
        System.debug(docObj);
        System.debug(docObj.isEmailDoc);
        if (docObj.isEmailDoc) {
            ContentDocumentLink cdlToInsert = new ContentDocumentLink(
                ContentDocumentId  = docObj.ContentDocumentId,
                LinkedEntityId = docTyp.Id,
                Visibility = 'AllUsers',
                ShareType = 'V'
            );

            List<ContentVersion> cvList = [ SELECT Id, Title, ContentDocumentId, CreatedDate, CreatedById, FileExtension, ContentDocument.CreatedById
                                            FROM ContentVersion WHERE ContentDocumentId = :docObj.ContentDocumentId];

            for (ContentVersion cVer : cvList) {
                cVer.Processed__c = true;
            }

            update cvList;
            insert cdlToInsert;
        }

        return docObj.Id;
    }

    @AuraEnabled
    public static Id discardTypification(String client, String doc){
        DocInfo docObj = (DocInfo)JSON.deserializeStrict(doc, DocInfo.class);
        ClientWrapper clientObj = (ClientWrapper)JSON.deserializeStrict(client, ClientWrapper.class);


        DocumentTypification__c docTyp = new DocumentTypification__c();
        docTyp.Id                               = docObj.docTypeId;
        docTyp.Valoracion__c                   = docObj.valoracionId;
        docTyp.Account__c                      = clientObj.clientId;
        docTyp.Name                             = clientObj.Name +' - '+ docObj.type;
        docTyp.Type__c                          = docObj.type;
        docTyp.RejectedReason__c                = docObj.rejectedReason;
        docTyp.Status__c                        = 'Rechazado';
        docTyp.RejectedReasonDescription__c     = docObj.rejectedReasonDescription;

        upsert docTyp;

        //Borro la relacion de los documentos con su email
        System.debug(docObj);
        System.debug(docObj.isEmailDoc);
        if (docObj.isEmailDoc) {
            ContentDocumentLink cdlToInsert = new ContentDocumentLink(
                ContentDocumentId  = docObj.ContentDocumentId,
                LinkedEntityId = docTyp.Id,
                Visibility = 'AllUsers',
                ShareType = 'V'
            );

            List<ContentVersion> cvList = [ SELECT Id, Title, ContentDocumentId, CreatedDate, CreatedById, FileExtension, ContentDocument.CreatedById
                                            FROM ContentVersion WHERE ContentDocumentId = :docObj.ContentDocumentId];

            for (ContentVersion cVer : cvList) {
                cVer.Processed__c = true;
            }

            update cvList;
            insert cdlToInsert;
        }

        return docObj.Id;
    }

    @AuraEnabled
    public static HerokuWrapper sendInfoHeroku(String client, String doc) {
        DocInfo    docObj    = (DocInfo)JSON.deserializeStrict(doc, DocInfo.class);
        ClientWrapper clientObj = (ClientWrapper)JSON.deserializeStrict(client, ClientWrapper.class);

        // 1) Solo tipos válidos
        if (!DocumentTypificationTriggerHelper.VALID_SEND_FILE_HEROKU.contains(docObj.type)) {
            return null;
        }

        // 2) Guard para Vida Laboral / Bases de Cotización:
        Boolean isVL = docObj.type == DocumentTypificationTriggerHelper.LABORAL_LIVE_DOCUMENT_TYPIFICATION;
        Boolean isBC = docObj.type == DocumentTypificationTriggerHelper.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION;
        if ((isVL || isBC) && String.isBlank(docObj.contentDocumentId)) {
            // Sin documento cargado, los tests esperan null, no SOQLException
            return null;
        }

        ContentVersion cvVidaLaboral;
        ContentVersion cvBaseCotizacion;

        // CASO 1: Parte Baja o Resolución Paro
        if (docObj.type == DocumentTypificationTriggerHelper.LEAVE_REPORT_DOCUMENT_TYPIFICATION || 
            docObj.type == DocumentTypificationTriggerHelper.UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION) 
        {
            List<DocumentTypification__c> vidaLabDoc = [
                SELECT Id 
                FROM DocumentTypification__c 
                WHERE Status__c = :DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION 
                AND Type__c   = :DocumentTypificationTriggerHelper.LABORAL_LIVE_DOCUMENT_TYPIFICATION 
                AND Valoracion__c = :docObj.valoracionId
            ];
            List<DocumentTypification__c> baseCotiDoc = [
                SELECT Id 
                FROM DocumentTypification__c 
                WHERE Status__c = :DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION 
                AND Type__c   = :DocumentTypificationTriggerHelper.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION 
                AND Valoracion__c = :docObj.valoracionId
            ];
            if (vidaLabDoc.isEmpty() || baseCotiDoc.isEmpty()) {
                return null;
            }
            cvVidaLaboral   = getFirstContentVersion(vidaLabDoc[0].Id);
            cvBaseCotizacion = getFirstContentVersion(baseCotiDoc[0].Id);
        }
        // CASO 2: Vida Laboral o Bases (ya hemos validado contentDocumentId arriba)
        else {
            // Recupero el content version del propio doc
            ContentVersion currentCV = [
                SELECT Id, Title, ContentDocumentId 
                FROM ContentVersion 
                WHERE ContentDocumentId = :docObj.contentDocumentId 
                LIMIT 1
            ];

            // Busco el complementary doc validado
            List<DocumentTypification__c> otherDocList = [
                SELECT Id 
                FROM DocumentTypification__c 
                WHERE Status__c = :DocumentTypificationTriggerHelper.VALIDATED_STATUS_DOCUMENT_TYPIFICATION
                AND Type__c   = :(
                    isVL 
                    ? DocumentTypificationTriggerHelper.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION 
                    : DocumentTypificationTriggerHelper.LABORAL_LIVE_DOCUMENT_TYPIFICATION
                )
                AND Valoracion__c = :docObj.valoracionId
            ];

            if (!otherDocList.isEmpty()) {
                ContentVersion otherCV = getFirstContentVersion(otherDocList[0].Id);
                if (isVL) {
                    cvVidaLaboral   = currentCV;
                    cvBaseCotizacion = otherCV;
                } else {
                    cvVidaLaboral   = otherCV;
                    cvBaseCotizacion = currentCV;
                }
            } 
            else if (isVL) {
                // Solo Vida Laboral subido → processVL
                cvVidaLaboral   = currentCV;
                cvBaseCotizacion = null;
            } else {
                // Solo bases sin Vida Laboral → no hacer nada
                return null;
            }
    }

    // Genero URLs
    String urlVida  = createDistributionUrl(cvVidaLaboral);
    String urlBases = (cvBaseCotizacion != null) 
                      ? createDistributionUrl(cvBaseCotizacion) 
                      : null;

    HerokuWrapper resp = new HerokuWrapper();
    resp.urlVida  = urlVida;
    resp.urlBases = urlBases;
    return resp;
    }
    
    private static ContentVersion getFirstContentVersion(Id docTypificationId) {
        List<ContentDocumentLink> docLinks = [
            SELECT ContentDocumentId FROM ContentDocumentLink 
            WHERE LinkedEntityId = :docTypificationId LIMIT 1
        ];
        if (docLinks.isEmpty()) return null;

        List<ContentVersion> cvs = [
            SELECT Id, Title, ContentDocumentId FROM ContentVersion 
            WHERE ContentDocumentId = :docLinks[0].ContentDocumentId ORDER BY CreatedDate DESC LIMIT 1
        ];
        return (cvs.isEmpty()) ? null : cvs[0];
    }

    private static String createDistributionUrl(ContentVersion cv) {
        if (cv == null) return null;

        List<ContentDistribution> duplicates = [
            SELECT Id FROM ContentDistribution WHERE ContentVersionId = :cv.Id LIMIT 1
        ];
        
        ContentDistribution cd;
        if (duplicates.isEmpty()) {
            cd = new ContentDistribution(
                Name = cv.Title,
                ContentVersionId = cv.Id,
                PreferencesAllowViewInBrowser = true,
                PreferencesLinkLatestVersion = true,
                PreferencesNotifyOnVisit = false,
                PreferencesPasswordRequired = false,
                PreferencesAllowOriginalDownload = true
            );
            insert cd;
        } else {
            cd = [SELECT Id FROM ContentDistribution WHERE Id = :duplicates[0].Id LIMIT 1];
        }

        cd = [SELECT ContentDownloadUrl FROM ContentDistribution WHERE Id = :cd.Id LIMIT 1];
        return cd.ContentDownloadUrl;
    }

    @AuraEnabled
    public static void callHerokuWS(String herokuWrapper, String clientId, String doc) {
        DocInfo docObj = (DocInfo)JSON.deserializeStrict(doc, DocInfo.class);
        HerokuWrapper urls = (HerokuWrapper)JSON.deserializeStrict(herokuWrapper, HerokuWrapper.class);
        Date dateToSend;

        // Establecer fecha según el tipo de documento
        if (docObj.type == DocumentTypificationTriggerHelper.LABORAL_LIVE_DOCUMENT_TYPIFICATION || 
            docObj.type == DocumentTypificationTriggerHelper.CONTRIBUTION_BASES_DOCUMENT_TYPIFICATION) {
            dateToSend = System.today();
        }
        if (docObj.type == DocumentTypificationTriggerHelper.LEAVE_REPORT_DOCUMENT_TYPIFICATION) {
            dateToSend = Date.valueOf(docObj.probableRetirementDate);
        }
        if (docObj.type == DocumentTypificationTriggerHelper.UNEMPLOYEMENT_RESOLUTION_DOCUMENT_TYPIFICATION) {
            dateToSend = Date.valueOf(docObj.serviceEndDate);
        }

        // Lógica condicional según URLs
        if (urls != null && urls.urlVida != null) {
            if (urls.urlBases != null) {
                // Llamar al endpoint /process
                HerokuIntegrationController.sendDataToHeroku(
                    String.valueOf(dateToSend), clientId, docObj.valoracionId, urls.urlVida, urls.urlBases
                );
            } else {
                // Llamar al endpoint /processVL
                HerokuIntegrationController.sendDataToHerokuOnlyVida(
                    String.valueOf(dateToSend), clientId, docObj.valoracionId, urls.urlVida
                );
            }
        }
    }

    @AuraEnabled
    public static void sendHerokuErrorEmail(String doc, String errorMessage){

        DocInfo docObj = (DocInfo)JSON.deserializeStrict(doc, DocInfo.class);
        
        String htmlBody = '<p>La tipificación de documento '+ docObj.id +' no ha podido ser enviada a Heroku por el siguiente error: <br/>'+ errorMessage;
        List<String> toAddresses = new List<String>();
        toAddresses.add('incidencias@campmanyabogados.com');
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(toAddresses);
        mail.setOrgWideEmailAddressId([SELECT Id, Address FROM OrgWideEmailAddress where address = 'andresrfdez@gmail.com'].Id);
        mail.setSubject('Problema en envío a Heroku');
        mail.setHtmlBody(htmlBody);
        Messaging.SendEmailResult ser =Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail })[0];
    }

    @AuraEnabled
    public static List<PicklistEntry> getDocumentTypificationTypes(){
        
        List<PicklistEntry> values = new List<PicklistEntry>();
        List<Schema.PicklistEntry> docTypeValues = DocumentTypification__c.Type__c.getDescribe().getPicklistValues();

        values.add(new PicklistEntry('- Nada -', ''));
        for (Schema.PicklistEntry value : docTypeValues) {
            values.add(new PicklistEntry(value.getLabel(), value.getValue()));
        }
        return values;
    }

    @AuraEnabled
    public static List<UserWrapper> getUsers(){
        
        List<UserWrapper> lstUserWrapper = new List<UserWrapper>();
        List<User> lstSalesforceUsers = [SELECT Id, Name FROM User WHERE Profile.UserLicense.MasterLabel = 'Salesforce' AND Division = 'G'];
        
        lstUserWrapper.add(new UserWrapper('- Nada -', ''));

        for (User user : lstSalesforceUsers) {
            lstUserWrapper.add(new UserWrapper(user.Name, user.Id));
        }
        return lstUserWrapper;
    }

    @AuraEnabled
    public static List<RecordTypeWrapper> getContrarioRecordTypes(){
        List<RecordType> lstRecordTypes = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Contrario__c'];

        List<RecordTypeWrapper> rtWrapperList = new List<RecordTypeWrapper>();
        for(RecordType rt : lstRecordTypes) {
            RecordTypeWrapper rtWrapper = new RecordTypeWrapper();
            rtWrapper.label = rt.Name;
            rtWrapper.value = rt.Id;
            rtWrapperList.add(rtWrapper);
        }
        
        return rtWrapperList;
    }

    @AuraEnabled
    public static Id insertContrario(String recordWrapper, String recordTypeId){
        List<FieldWrapper> fieldList = (List<FieldWrapper>) JSON.deserialize(recordWrapper, List<FieldWrapper>.class);
        Contrario__c contrario = new Contrario__c();
        contrario.put('RecordTypeId', recordTypeId);
        
        for (FieldWrapper field : fieldList) {
            if(field.value != null) {
                if(field.type == 'number') {
                    contrario.put(field.apiName, Double.valueOf(field.value));
    
                } else {
                    contrario.put(field.apiName, field.value);
                }
            }
        }
    
        insert contrario;
        return contrario.Id;
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getSentences(Id valorationId) {
        List<Map<String, String>> options = new List<Map<String, String>>();

        try {
            List<Sentence__c> sentences = [
                SELECT Id, Name, SentenceNumber__c
                FROM Sentence__c
                WHERE Valoration__c = :valorationId
                ORDER BY CreatedDate DESC
            ];

            for (Sentence__c sentence : sentences) {
                Map<String, String> option = new Map<String, String>();
                option.put('label', sentence.SentenceNumber__c != null ? sentence.SentenceNumber__c : sentence.Name);
                option.put('value', sentence.Id);
                options.add(option);
            }

        } catch (Exception e) {
            System.debug('Error en getSentences: ' + e.getMessage());
        }

        return options;
    }

    @AuraEnabled(cacheable=true)
    public static Id getValoracionIdFromContentDocumentSimple(Id contentDocumentId) {
        try {
            List<ContentDocumentLink> links = [
                SELECT LinkedEntityId, LinkedEntity.Type
                FROM ContentDocumentLink
                WHERE ContentDocumentId = :contentDocumentId
            ];

            for (ContentDocumentLink link : links) {
                if(link.LinkedEntity.Type == 'Valoracion__c'){
                    return link.LinkedEntityId;
                }            
            }   
            
            return null;
            
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage());
            return null;
        }
    }

    @AuraEnabled
    public static List<PicklistEntry> getINSSResolution(Id valorationId){
        List<PicklistEntry> wrapper = new List<PicklistEntry>();
        for(INSSResolution__c inss : [SELECT Id, ResolutionType__c, NotificationDate__c FROM INSSResolution__c WHERE Valoration__c = :valorationId ]) {
            if(inss.ResolutionType__c != null || inss.NotificationDate__c != null) {
                wrapper.add(new PicklistEntry(String.valueOf(inss.ResolutionType__c +' - '+ inss.NotificationDate__c.format()), inss.Id));
            }
        }
        return wrapper;
    }

    private static void createDNITypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.ValidityDateDNI__c = Date.valueOf(docObj.validityDateDNI);

        //Se actualiza los datos del cliente
        Account acc = new Account();
        acc.Id = clientObj.clientId;
        acc.FirstName = clientObj.FirstName;
        acc.LastName = clientObj.LastName;
        acc.PersonBirthdate = Date.valueOf(clientObj.PersonBirthdate);
        acc.DNI__pc = clientObj.DNI; // Actualizar el DNI del Account
        update acc;
    }

    private static void createInformeMedicoTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DiseaseDetail__c = docObj.diseaseDetailId;
        docTyp.DocumentDate__c  = Date.valueOf(docObj.documentDate);
        docTyp.ReportType__c    = docObj.reportType;
        docTyp.Specialty__c     = docObj.speciality;
        docTyp.Description__c   = docObj.description;
        docTyp.Plan__c          = docObj.plan;
    }

    private static void createCertificadoIAETypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c  = Date.valueOf(docObj.documentDate);
        docTyp.EntryDate__c     = Date.valueOf(docObj.entryDate);
        docTyp.IAEGroup__c      = docObj.grupoIAE;
        docTyp.ActivityType__c  = docObj.activityType;
    }

    private static void createContratoTrabajoTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.Profession__c                = docObj.profession;
        docTyp.EntryDate__c                 = Date.valueOf(docObj.entryDate);
        docTyp.ProfessionalCategory__c      = docObj.professionalCategory;
        docTyp.Company__c                   = docObj.company;
        if(docObj.laboralSituationId != null){
            docTyp.LaboralSituationDetail__c    = docObj.laboralSituationId;
        }
        
    }

    private static void createResolucionParoTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        
        docTyp.LaboralSituationDetail__c    = docObj.laboralSituationId;
        docTyp.EntryDate__c                 = Date.valueOf(docObj.entryDate);
        docTyp.DocumentDate__c              = Date.valueOf(docObj.documentDate);
        docTyp.ServiceEndDate__c            = Date.valueOf(docObj.serviceEndDate);
        docTyp.RegulatoryBase__c            = docObj.regulatoryBase;
        docTyp.InitialAmount__c             = docObj.initialAmount;  

        LaborSituationDetail__c lsd = new LaborSituationDetail__c(
            Id = docObj.laboralSituationId,
            InitialDate__c = Date.valueOf(docObj.entryDate),
            ProbablyDate__c = Date.valueOf(docObj.serviceEndDate)
        );

        update lsd;
    }

    private static void createParteBajaTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.LaboralSituationDetail__c    = docObj.laboralSituationId;
        docTyp.EntryDate__c                 = Date.valueOf(docObj.entryDate);
        docTyp.DocumentDate__c              = Date.valueOf(docObj.documentDate);
        docTyp.ProbableRetirementDate__c    = Date.valueOf(docObj.probableRetirementDate);
        docTyp.Diagnostic__c                = docObj.diagnostic;   
        
        LaborSituationDetail__c lsd = new LaborSituationDetail__c(
            Id = docObj.laboralSituationId,
            InitialDate__c = Date.valueOf(docObj.entryDate),
            ProbablyDate__c = Date.valueOf(docObj.probableRetirementDate)
        );
        update lsd;
    }

    private static void createIMSTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
        docTyp.Diagnostic__c        = docObj.diagnostic;   
        docTyp.CourtDate__c         = Date.valueOf(docObj.courtDate);
        docTyp.Conclusion__c        = docObj.conclusion;   
        docTyp.Resolution__c        = docObj.inssResolutionId;
    }

    private static void createCartaDespidoTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c  = Date.valueOf(docObj.documentDate);
        docTyp.DismissalType__c = docObj.dismissalType;   
        docTyp.DismissalDate__c = Date.valueOf(docObj.dismissalDate);
        docTyp.Company__c       = docObj.company;
        docTyp.DateEffect__c   = Date.valueOf(docObj.dismissalDate);     
        
        Valoracion__c val = new Valoracion__c(
            Id = docObj.valoracionId,
            DismissalDate__c = Date.valueOf(docObj.documentDate),
            DismissalType__c = docObj.dismissalType,
            Empresa__c = docObj.company
        );
        update val;
    }

    private static void createFiniquitoTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c  = Date.valueOf(docObj.documentDate);
        docTyp.Description__c   = docObj.description;   
        docTyp.InitialAmount__c = docObj.initialAmount;
        docTyp.Company__c       = docObj.company;        
    }

    private static void createCondicionesParticularesTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c          = Date.valueOf(docObj.documentDate);
        docTyp.DateEffect__c            = Date.valueOf(docObj.dateEffect);   
        docTyp.InitialAmount__c         = docObj.initialAmount;
        docTyp.PolicyNumber__c          = docObj.policyNumber;        
        docTyp.CoveredContingencies__c  = docObj.coveredContingencies;        
        docTyp.InsuranceType__c         = docObj.insuranceType;        
        docTyp.Company__c               = docObj.company;      
        
        Valoracion__c val = new Valoracion__c(
            Id = docObj.valoracionId,
            Empresa__c = docObj.company
        );
        update val;
    }

    private static void createCondicionesGeneralesTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c          = Date.valueOf(docObj.documentDate);        
        docTyp.Company__c               = docObj.company;        
    }

    private static void createCuestionarioSaludTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c          = Date.valueOf(docObj.documentDate);       
        docTyp.Company__c               = docObj.company;        
    }

    private static void createInformeEmpleoTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.LaboralSituationDetail__c    = docObj.laboralSituationId;
        docTyp.EntryDate__c                 = Date.valueOf(docObj.entryDate);
        docTyp.DocumentDate__c              = Date.valueOf(docObj.documentDate);
        docTyp.Situation__c                 = docObj.situation;   
        
        // LaborSituationDetail__c lsd = new LaborSituationDetail__c(
        //     Id = docObj.laboralSituationId,
        //     InitialDate__c = Date.valueOf(docObj.entryDate)
        // );

        // update lsd;
    }

    private static void createGradoDiscapacidadTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DateEffect__c        = Date.valueOf(docObj.dateEffect);
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
        docTyp.Percentage__c        = docObj.percentage;   
        docTyp.ThirdPerson__c       = docObj.thirdPerson;   
        docTyp.MobilityScale__c     = docObj.mobilityScale;   
    }

    private static void createDependenciaTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DateEffect__c        = Date.valueOf(docObj.dateEffect);
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
        docTyp.RecognisedGrade__c   = docObj.recognisedGrade;   
    }

    private static void createServiciosPrestadosTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
        docTyp.Organization__c      = docObj.organization;
    }

    private static void createNombramientoTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c              = Date.valueOf(docObj.documentDate);
        docTyp.LaboralSituationDetail__c    = docObj.laboralSituationId;
        docTyp.Profession__c                = docObj.profession;
        docTyp.AppointmentDate__c           = Date.valueOf(docObj.appointmentDate);
    }

    private static void createNominaTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
        docTyp.Company__c           = docObj.company;
        docTyp.CCBase__c            = docObj.ccBase;
        docTyp.ATBase__c            = docObj.atBase;
        docTyp.LastPayroll__c       = docObj.ultimaNomina;
    }

    private static void createCertificadoDefuncionTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
        docTyp.DeceasedDate__c      = Date.valueOf(docObj.deceasedDate);
    }

    private static void createLibrofamiliaTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
    }

    private static void createVidaLaboralTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
    }

    private static void createBaseCotizacionTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
    }

    private static void createINSSResolution(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.Id                       = docObj.docTypeId;
        docTyp.DocumentDate__c          = Date.valueOf(docObj.documentDate);
        docTyp.Organ__c                 = docObj.organId;
        docTyp.INSSResolutionType__c    = docObj.resolutionType;

        upsert docTyp;

        Valoracion__c val = new Valoracion__c(
            Id = docObj.valoracionId,
            EndDate__c = Date.valueOf(docObj.endDate),
            NotificationDate__c = Date.valueOf(docObj.notificationDate)
        );
        update val;
        
        List<INSSResolution__c> inssResol = [SELECT Id FROM INSSResolution__c WHERE Valoration__c = :docObj.valoracionId];
        if(!inssResol.isEmpty()) {
            INSSResolution__c inss = new INSSResolution__c(
                Id = inssResol[0].Id,
                NotificationDate__c = Date.valueOf(docObj.notificationDate),
                ResolutionDate__c = Date.valueOf(docObj.documentDate),
                ResolutionType__c = docObj.resolutionType,
                EndDate__c = Date.valueOf(docObj.endDate),
                INSS__c = docObj.organId
            );
            update inss;
        }       
    }

    private static void createSentencia(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c          = Date.valueOf(docObj.documentDate);
        docTyp.Sentence__c              = docObj.sentenceId;
        
        Sentence__c sentence = new Sentence__c(
            Id                      = docObj.sentenceId,
            SentenceNumber__c       = docObj.sentenceNumber,
            Court__c                = docObj.courtId,
            SentenceDecision__c     = docObj.sentenceDecision,
            RatioDecidendi__c       = docObj.ratioDecidendi,
            ProvenFact__c           = docObj.provenFact
        );

        update sentence;
    }

    private static void createSeguroDeVidaTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c          = Date.valueOf(docObj.documentDate);
        docTyp.DateEffect__c            = Date.valueOf(docObj.dateEffect);   
        docTyp.InitialAmount__c         = docObj.initialAmount;
        docTyp.PolicyNumber__c          = docObj.policyNumber;        
        docTyp.CoveredContingencies__c  = docObj.coveredContingencies;        
        docTyp.InsuranceType__c         = docObj.insuranceType;        
        docTyp.Company__c               = docObj.company;        
    }

    private static void createInformeSintesisTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
        docTyp.Diagnostic__c        = docObj.diagnostic;   
        docTyp.CourtDate__c         = Date.valueOf(docObj.courtDate);
        docTyp.Conclusion__c        = docObj.conclusion;   
        docTyp.Resolution__c        = docObj.inssResolutionId;
    }

    private static void createRecargoPrestacionesTypification(DocumentTypification__c docTyp, DocInfo docObj, ClientWrapper clientObj) {
        docTyp.DocumentDate__c      = Date.valueOf(docObj.documentDate);
    }

    private static ClientWrapper getValoraciones(String recordId, String status) {
        List<DocInfo> documentList = new List<DocInfo>();

        //Nos traemos los documentos pendientes de validar
        Map<Id, DocumentTypification__c> docList = new Map<Id, DocumentTypification__c>([
                                                SELECT Id, Name, Status__c, Type__c, Valoracion__c, Valoracion__r.Name, DiseaseDetail__c, 
                                                        DiseaseDetail__r.Disease__r.Name, RejectedReason__c
                                                FROM DocumentTypification__c 
                                                WHERE Valoracion__c = :recordId AND Status__c = :status]
                                            );
        System.debug(docList);
        System.debug(recordId);
        //Se busca los documentos relacionados con esas valoraciones
        Set<Id> linkedEntityIds = new Set<Id>();
        if (docList != null) {
            linkedEntityIds.addAll(docList.keySet());
        }

        List<ContentDocumentLink> cdlClientList = new List<ContentDocumentLink>();

        if (!linkedEntityIds.isEmpty()) {
            cdlClientList = [ 
                SELECT Id, LinkedEntityId, ContentDocumentId, IsDeleted, SystemModstamp, ShareType, Visibility, ContentDocument.FileExtension, ContentDocument.FileType
                FROM ContentDocumentLink
                WHERE LinkedEntityId IN :linkedEntityIds
            ];
        }

        //Se crea y rellena un mapa donde se gurada el Id de la tipificación con el Id de su documento
        Map<Id, Id> docTypMap = new Map<Id, Id>();
        for (ContentDocumentLink cdl : cdlClientList) {
            docTypMap.put(cdl.LinkedEntityId, cdl.ContentDocumentId);
        }

        List<ContentVersion> cvList = [SELECT Id, Title, ContentDocumentId, CreatedDate, CreatedById, FileExtension, ContentDocument.CreatedById
                                        FROM ContentVersion WHERE ContentDocumentId IN :docTypMap.values()];
        //Se crea y rellena un mapa donde se gurada el Id del documento con el ContentVersion relacionado
        Map<Id, ContentVersion> contVerMap = new Map<Id, ContentVersion>();
        for (ContentVersion cv : cvList) {
            contVerMap.put(cv.ContentDocumentId, cv);
        }

        List<INSSResolution__c> inssResol = [SELECT Id FROM INSSResolution__c WHERE Valoration__c = :recordId];
        // System.debug('INSS: '+ inssResol[0].Id);

        for (DocumentTypification__c docType : docList.values()) {
            ContentVersion cv = contVerMap.get(docTypMap.get(docType.Id));

            if(cv != null){
                DocInfo doc = new DocInfo();
                System.debug('cv.Title1:' + cv.Title);
                doc.url                 = '/sfc/servlet.shepherd/document/download/' + cv.ContentDocumentId;
                doc.extension           = cv.FileExtension;
                doc.title               = cv.Title;
                doc.id                  = cv.Id;
                doc.contentDocumentId   = cv.ContentDocumentId;
                doc.ownerId             = cv.CreatedById;
                doc.createdDate         = cv.CreatedDate.format('dd/MM/yyyy HH:mm:ss');
                doc.name                = docType.Name;
                doc.type                = docType.Type__c;
                doc.docTypeId           = docType.Id;
                doc.docTypeUrl          = '/'+docType.Id;
                doc.valoracionName      = docType.Valoracion__r.Name;
                doc.valoracionId        = docType.Valoracion__c;
                doc.diseaseDetailId     = docType.DiseaseDetail__c;
                doc.diseaseDetailName   = docType.DiseaseDetail__r.Disease__r.Name;
                doc.isEmailDoc          = false;
                doc.rejectedReason      = docType.RejectedReason__c;
                doc.inssResolutionId    = !inssResol.isEmpty() ? inssResol[0].Id : null;
                documentList.add(doc);
            }
        }

        
        Valoracion__c val = [SELECT Id, Name, OwnerId, Owner.Name, Opportunity__r.AccountId, Opportunity__r.Account.Name, 
                                    Opportunity__r.Account.PersonBirthdate, Opportunity__r.Account.DNI__pc,
                                    Opportunity__r.Account.FirstName, Opportunity__r.Account.LastName
                            FROM Valoracion__c 
                            WHERE Id = :recordId];

        //Me traigo todos los Emails del cliente
        Map<Id, EmailMessage> emList = new Map<Id, EmailMessage>([
                                        SELECT Id 
                                        FROM EmailMessage 
                                        WHERE ParentId IN (SELECT  Id FROM Case WHERE AccountId = :val.Opportunity__r.AccountId)
                                    ]);

        if(status == PENDING_DOCUMENT_STATUS){
            System.debug(emList);
            //Se busca los documentos relacionados con los emails o la valoracion o el cliente
            List<ContentDocumentLink> cdlEmailList = [ SELECT Id, LinkedEntityId, ContentDocumentId, IsDeleted, SystemModstamp, ShareType, Visibility, ContentDocument.FileExtension, ContentDocument.FileType
                                                        FROM ContentDocumentLink
                                                        WHERE (LinkedEntityId IN :emList.keySet() OR LinkedEntityId = :recordId OR LinkedEntityId = :val.Opportunity__r.AccountId) AND ContentDocument.FileType != 'SNOTE'
                                                        ];
            System.debug('recordId: ' + recordId);
            System.debug('cdlEmailList: ' + cdlEmailList);
            //Se crea y rellena un mapa donde se gurada el Id de la tipificación con el Id de su documento
            Set<Id> documentSetId = new Set<Id>();
            for (ContentDocumentLink cdl : cdlEmailList) {
                documentSetId.add(cdl.ContentDocumentId);
            }

            List<ContentVersion> cvEmailList = [SELECT Id, Title, ContentDocumentId, CreatedDate, CreatedById, FileExtension, ContentDocument.CreatedById
                                                FROM ContentVersion WHERE ContentDocumentId IN :documentSetId AND Processed__c = false];
            for (ContentVersion cv : cvEmailList) {
                DocInfo doc = new DocInfo();
                System.debug('cv.Title2:' + cv.Title);
                doc.url                 = '/sfc/servlet.shepherd/document/download/' + cv.ContentDocumentId;
                doc.extension           = cv.FileExtension;
                doc.title               = cv.Title;
                doc.id                  = cv.Id;
                doc.contentDocumentId   = cv.ContentDocumentId;
                doc.ownerId             = cv.CreatedById;
                doc.createdDate         = cv.CreatedDate.format('dd/MM/yyyy HH:mm:ss');
                doc.valoracionName      = val.Name;
                doc.valoracionId        = val.Id;
                doc.isEmailDoc          = true;
                // doc.type                = docType.Type__c;
                // doc.docTypeId           = docType.Id;
                
                // doc.diseaseDetailId     = docType.DiseaseDetail__c;
                // doc.diseaseDetailName   = docType.DiseaseDetail__r.Disease__r.Name;
                documentList.add(doc);
            }
        }

        List<DiseaseDetail__c> disDet = [SELECT Id, Disease__r.Name FROM DiseaseDetail__c WHERE Account__c = :val.Opportunity__r.AccountId];
        List<LaborSituationDetail__c> labSit = [SELECT Id, Name FROM LaborSituationDetail__c WHERE Cliente__c = :val.Opportunity__r.AccountId ORDER BY CreatedDate DESC];

        ClientWrapper cw = new ClientWrapper();
        cw.Name                 = val.Opportunity__r.Account.Name; 
        cw.FirstName            = val.Opportunity__r.Account.FirstName; 
        cw.LastName             = val.Opportunity__r.Account.LastName; 
        cw.PersonBirthdate      = val.Opportunity__r.Account.PersonBirthdate; 
        cw.DNI                  = val.Opportunity__r.Account.DNI__pc; 
        cw.clientId             = val.Opportunity__r.AccountId; 
        cw.documentList         = documentList; 
        cw.valorationList       = new List<Valoracion__c> { val };
        cw.diseaseList          = disDet;
        cw.laboralSituationList = labSit;
        return cw;
    }


    private static ClientWrapper getAccount(String recordId, String status) {

        List<DocInfo> documentList = new List<DocInfo>();

        Map<Id, Valoracion__c> mapValorations = new Map<Id, Valoracion__c>([SELECT Id, Name, Opportunity__r.AccountId, Opportunity__r.Account.Name, 
                                                        Opportunity__r.Account.PersonBirthdate, Opportunity__r.Account.DNI__pc,
                                                        Opportunity__r.Account.FirstName, Opportunity__r.Account.LastName
                                                FROM Valoracion__c 
                                                WHERE Opportunity__r.AccountId = :recordId]);


        //Nos traemos los documentos pendientes de validar
        Map<Id, DocumentTypification__c> docList = new Map<Id, DocumentTypification__c>([
                                                SELECT Id, Name, Status__c, Type__c, Valoracion__c, Valoracion__r.Name, DiseaseDetail__c, 
                                                        DiseaseDetail__r.Disease__r.Name, RejectedReason__c
                                                FROM DocumentTypification__c 
                                                WHERE Valoracion__c IN :mapValorations.keySet() AND Status__c = :status]
                                            );

        //Se busca los documentos relacionados con esas valoraciones
        List<ContentDocumentLink> cdlClientList = [ SELECT Id, LinkedEntityId, ContentDocumentId, IsDeleted, SystemModstamp, ShareType, Visibility, ContentDocument.FileExtension, ContentDocument.FileType
                                                    FROM ContentDocumentLink
                                                    WHERE LinkedEntityId IN :docList.keySet() ];

        //Se crea y rellena un mapa donde se gurada el Id de la tipificación con el Id de su documento
        Map<Id, Id> docTypMap = new Map<Id, Id>();
        for (ContentDocumentLink cdl : cdlClientList) {
            docTypMap.put(cdl.LinkedEntityId, cdl.ContentDocumentId);
        }

        List<ContentVersion> cvList = [SELECT Id, Title, ContentDocumentId, CreatedDate, CreatedById, FileExtension, ContentDocument.CreatedById
                                        FROM ContentVersion WHERE ContentDocumentId IN :docTypMap.values()];

        //Se crea y rellena un mapa donde se gurada el Id del documento con el ContentVersion relacionado
        Map<Id, ContentVersion> contVerMap = new Map<Id, ContentVersion>();
        for (ContentVersion cv : cvList) {
            contVerMap.put(cv.ContentDocumentId, cv);
        }

        for (DocumentTypification__c docType : docList.values()) {
            ContentVersion cv = contVerMap.get(docTypMap.get(docType.Id));

            if(cv != null){
                DocInfo doc = new DocInfo();
                doc.url                 = '/sfc/servlet.shepherd/document/download/' + cv.ContentDocumentId;
                doc.extension           = cv.FileExtension;
                doc.title               = cv.Title;
                doc.id                  = cv.Id;
                doc.contentDocumentId   = cv.ContentDocumentId;
                doc.ownerId             = cv.CreatedById;
                doc.createdDate         = cv.CreatedDate.format('dd/MM/yyyy HH:mm:ss');
                doc.name                = docType.Name;
                doc.type                = docType.Type__c;
                doc.docTypeId           = docType.Id;
                doc.docTypeUrl          = '/'+docType.Id;
                doc.valoracionName      = docType.Valoracion__r.Name;
                doc.valoracionId        = docType.Valoracion__c;
                doc.diseaseDetailId     = docType.DiseaseDetail__c;
                doc.diseaseDetailName   = docType.DiseaseDetail__r.Disease__r.Name;
                doc.isEmailDoc          = false;
                doc.rejectedReason      = docType.RejectedReason__c;
                documentList.add(doc);
            }
        }

        //Me traigo todos los Emails del cliente
        Map<Id, EmailMessage> emList = new Map<Id, EmailMessage>([
                                        SELECT Id 
                                        FROM EmailMessage 
                                        WHERE ParentId IN (SELECT  Id FROM Case WHERE AccountId = :recordId)
                                    ]);

        if(status == PENDING_DOCUMENT_STATUS){
            System.debug(emList);
            //Se busca los documentos relacionados con los emails
            List<ContentDocumentLink> cdlEmailList = [ SELECT Id, LinkedEntityId, ContentDocumentId, IsDeleted, SystemModstamp, ShareType, Visibility, ContentDocument.FileExtension, ContentDocument.FileType
                                                        FROM ContentDocumentLink
                                                        WHERE (LinkedEntityId IN :emList.keySet() OR LinkedEntityId IN :mapValorations.keySet() OR LinkedEntityId = :recordId) AND ContentDocument.FileType != 'SNOTE'
                                                        ];

            //Se crea y rellena un mapa donde se gurada el Id de la tipificación con el Id de su documento
            Map<Id, ID> documentSetId = new Map<Id, Id>();
            for (ContentDocumentLink cdl : cdlEmailList) {
                documentSetId.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
            }

            List<ContentVersion> cvEmailList = [SELECT Id, Title, ContentDocumentId, CreatedDate, CreatedById, FileExtension, ContentDocument.CreatedById
                                                FROM ContentVersion WHERE ContentDocumentId IN :documentSetId.keySet() AND Processed__c = false];
            for (ContentVersion cv : cvEmailList) {
    
                DocInfo doc = new DocInfo();
                doc.url                 = '/sfc/servlet.shepherd/document/download/' + cv.ContentDocumentId;
                doc.extension           = cv.FileExtension;
                doc.title               = cv.Title;
                doc.id                  = cv.Id;
                doc.contentDocumentId   = cv.ContentDocumentId;
                doc.ownerId             = cv.CreatedById;
                doc.createdDate         = cv.CreatedDate.format('dd/MM/yyyy HH:mm:ss');
                doc.valoracionName      = mapValorations.get(documentSetId.get(cv.ContentDocumentId)) != null ? mapValorations.get(documentSetId.get(cv.ContentDocumentId)).Name : null;
                doc.valoracionId        = mapValorations.get(documentSetId.get(cv.ContentDocumentId)) != null ? mapValorations.get(documentSetId.get(cv.ContentDocumentId)).Id : null;
                doc.isEmailDoc          = true;
                // doc.type                = docType.Type__c;
                // doc.docTypeId           = docType.Id;
                
                // doc.diseaseDetailId     = docType.DiseaseDetail__c;
                // doc.diseaseDetailName   = docType.DiseaseDetail__r.Disease__r.Name;
                documentList.add(doc);
            }
        }

        List<DiseaseDetail__c> disDet = [SELECT Id, Disease__r.Name FROM DiseaseDetail__c WHERE Account__c = :recordId];
        List<LaborSituationDetail__c> labSit = [SELECT Id, Name FROM LaborSituationDetail__c WHERE Cliente__c = :recordId ORDER BY CreatedDate DESC];
        Account acct = [SELECT Id, Name, FirstName, LastName, PersonBirthdate, DNI__pc FROM Account WHERE Id = :recordId];

        ClientWrapper cw = new ClientWrapper();
        cw.Name                 = acct.Name; 
        cw.FirstName            = acct.FirstName; 
        cw.LastName             = acct.LastName; 
        cw.PersonBirthdate      = acct.PersonBirthdate; 
        cw.DNI                  = acct.DNI__pc; 
        cw.clientId             = acct.Id; 
        cw.documentList         = documentList; 
        cw.valorationList.addAll(mapValorations.values());
        cw.diseaseList          = disDet;
        cw.laboralSituationList = labSit;
        return cw;
    }



    public class ClientWrapper{
        @AuraEnabled public String Name;
        @AuraEnabled public String FirstName;
        @AuraEnabled public String LastName;
        @AuraEnabled public Date PersonBirthdate;
        @AuraEnabled public String PersonEmail;
        @AuraEnabled public String Phone;
        @AuraEnabled public String DNI;
        @AuraEnabled public String OwnerId;
        @AuraEnabled public String OwnerName;
        @AuraEnabled public String clientId;
        @AuraEnabled public List<DocInfo> documentList = new List<DocInfo>();
        @AuraEnabled public List<Valoracion__c> valorationList = new List<Valoracion__c>();
        @AuraEnabled public List<DiseaseDetail__c> diseaseList = new List<DiseaseDetail__c>();
        @AuraEnabled public List<LaborSituationDetail__c> laboralSituationList = new List<LaborSituationDetail__c>();

        public ClientWrapper(){
        }

        public ClientWrapper(String name,List<DocInfo> documentList ){
            this.name = name;
            this.documentList = documentList;
        }
    }

    public class ValoracionWrapper {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public List<DocInfo> documents = new List<DocInfo>();

        public ValoracionWrapper() {}
    }

    public class DocInfo{
        @AuraEnabled public String url;
        @AuraEnabled public String extension;
        @AuraEnabled public String name;
        @AuraEnabled public String title;
        @AuraEnabled public String id;
        @AuraEnabled public String linkentityId;
        @AuraEnabled public String ownerId;
        @AuraEnabled public String createdBy;
        @AuraEnabled public String contentDocumentId;
        @AuraEnabled public String createdDate;
        @AuraEnabled public String type;
        @AuraEnabled public String docTypeId;
        @AuraEnabled public String docTypeUrl;
        @AuraEnabled public String valoracionName;
        @AuraEnabled public String valoracionId;
        @AuraEnabled public String urlValoracion;
        @AuraEnabled public String validityDateDNI;
        @AuraEnabled public String diseaseDetailId;
        @AuraEnabled public String diseaseDetailName;
        @AuraEnabled public String documentDate;
        @AuraEnabled public String reportType;
        @AuraEnabled public String speciality;
        @AuraEnabled public String description;
        @AuraEnabled public String plan;
        @AuraEnabled public String entryDate;
        @AuraEnabled public String grupoIAE;
        @AuraEnabled public String activityType;
        @AuraEnabled public String profession;
        @AuraEnabled public String collectiveBargaining;
        @AuraEnabled public String professionalCategory;
        @AuraEnabled public String company;
        @AuraEnabled public String laboralSituationId;
        @AuraEnabled public String serviceEndDate;
        @AuraEnabled public Double regulatoryBase;
        @AuraEnabled public Double initialAmount;
        @AuraEnabled public String probableRetirementDate;
        @AuraEnabled public String diagnostic;
        @AuraEnabled public String courtDate;
        @AuraEnabled public String conclusion;
        @AuraEnabled public String dismissalDate;
        @AuraEnabled public String dismissalType;
        @AuraEnabled public String policyNumber;
        @AuraEnabled public String coveredContingencies;
        @AuraEnabled public String insuranceType;
        @AuraEnabled public Double percentage;
        @AuraEnabled public String situation;
        @AuraEnabled public String dateEffect;
        @AuraEnabled public Boolean thirdPerson;
        @AuraEnabled public Double mobilityScale;
        @AuraEnabled public String recognisedGrade;
        @AuraEnabled public String organization;
        @AuraEnabled public String appointmentDate;
        @AuraEnabled public Double ccBase;
        @AuraEnabled public Double atBase;
        @AuraEnabled public Boolean ultimaNomina;
        @AuraEnabled public String deceasedDate;
        @AuraEnabled public String rejectedReason;
        @AuraEnabled public String rejectedReasonDescription;
        @AuraEnabled public Boolean isEmailDoc;
        @AuraEnabled public String inssResolutionId;
        @AuraEnabled public Date notificationDate;
        @AuraEnabled public String organId;
        @AuraEnabled public String resolutionType;
        @AuraEnabled public String sentenceId;
        @AuraEnabled public String sentenceNumber;
        @AuraEnabled public String courtId;
        @AuraEnabled public String sentenceDecision;
        @AuraEnabled public String ratioDecidendi;
        @AuraEnabled public String provenFact;
        @AuraEnabled public String endDate;
        @AuraEnabled public String dni;

        @AuraEnabled public Boolean isDni;
        @AuraEnabled public Boolean isCertSerPrestados;
        @AuraEnabled public Boolean isParteBaja;
        @AuraEnabled public Boolean isResolucionParo;
        @AuraEnabled public Boolean isVidaLaboral;
        @AuraEnabled public Boolean isBasesCotizacion;
        @AuraEnabled public Boolean isInformeMedico;
        @AuraEnabled public Boolean isCertificadoIAE;
        @AuraEnabled public Boolean isContratoTrabajo;
        @AuraEnabled public Boolean isIMSDictamen;
        @AuraEnabled public Boolean isCartaDespido;
        @AuraEnabled public Boolean isFiniquito;
        @AuraEnabled public Boolean isCondicionesParticulares;
        @AuraEnabled public Boolean isCondicionesGenerales;
        @AuraEnabled public Boolean isCuestionarioSalud;
        @AuraEnabled public Boolean isInformeEmpleo;
        @AuraEnabled public Boolean isGradoDiscapacidad;
        @AuraEnabled public Boolean isDependencia;
        @AuraEnabled public Boolean isServiciosPrestados;
        @AuraEnabled public Boolean isNombramiento;
        @AuraEnabled public Boolean isNomina;
        @AuraEnabled public Boolean isCertificadoDefuncion;
        @AuraEnabled public Boolean isLibroFamilia;
        @AuraEnabled public Boolean isINSSResolution;
        @AuraEnabled public Boolean isSentencia;
        @AuraEnabled public Boolean isSeguroDeVida;
        @AuraEnabled public Boolean isInformeSintesis;
        @AuraEnabled public Boolean isRecargoPrestaciones;
    }

    public class HerokuWrapper{
        @AuraEnabled public String urlVida;
        @AuraEnabled public String urlBases;
        @AuraEnabled public String mode;
    }

    public class PicklistEntry {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        @AuraEnabled public Boolean selected;

        public PicklistEntry(String label, String value) {
            this.label = label;
            this.value = value;
            selected = false;
        }
    }

    public class UserWrapper {
        @AuraEnabled public String label;
        @AuraEnabled public String value;

        public UserWrapper(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    public class RecordTypeWrapper {
        @AuraEnabled public String label;
        @AuraEnabled public String value;

        public RecordTypeWrapper() {}
    }

    public class FieldWrapper {
        @AuraEnabled public String apiName;
        @AuraEnabled public String value;
        @AuraEnabled public Boolean required;
        @AuraEnabled public String type;

        public FieldWrapper() {}
    }
  @AuraEnabled(cacheable=true)
  public static DocumentTypification__c getDocumentTypificationByContentDocument(String contentDocumentId) {
      // Buscar todos los ContentDocumentLinks relacionados
      List<ContentDocumentLink> cdLinks = [
          SELECT LinkedEntityId
          FROM ContentDocumentLink
          WHERE ContentDocumentId = :contentDocumentId
      ];
      
      if (cdLinks.isEmpty()) {
          return null;
      }
      
      // Filtrar por tipo DocumentTypification__c usando getSObjectType()
      Id docTypificationId = null;
      String docTypPrefix = DocumentTypification__c.SObjectType.getDescribe().getKeyPrefix();

      for (ContentDocumentLink cdl : cdLinks) {
          String entityIdStr = String.valueOf(cdl.LinkedEntityId);
          if (entityIdStr.startsWith(docTypPrefix)) {
              docTypificationId = cdl.LinkedEntityId;
              break;
          }
      }

      if (docTypificationId == null) {
          return null;
      }

      // Obtener el DocumentTypification__c con todos los campos necesarios
      List<DocumentTypification__c> docTypList = [
          SELECT Id, DocumentDate__c, ReportType__c, Specialty__c,
                 Description__c, Plan__c, DiseaseDetail__c,
                 Type__c, Status__c, Valoracion__c, DNI__c, ValidityDateDNI__c
          FROM DocumentTypification__c
          WHERE Id = :docTypificationId
          LIMIT 1
      ];

      return docTypList.isEmpty() ? null : docTypList[0];
  }
  
  @AuraEnabled
  public static Id findOrCreateCompany(String companyName) {
      try {
          if (String.isBlank(companyName)) {
              throw new AuraHandledException('El nombre de la empresa no puede estar vacío');
          }

          // Obtener el RecordType "Empresa"
          Id companyRecordTypeId = Schema.SObjectType.Contrario__c
              .getRecordTypeInfosByName()
              .get('Empresa')
              .getRecordTypeId();

          // Buscar directamente por similitud en la BD
          String searchPattern = '%' + String.escapeSingleQuotes(companyName) + '%';
          List<Contrario__c> companies = [
              SELECT Id, Name
              FROM Contrario__c
              WHERE RecordTypeId = :companyRecordTypeId
                  AND Name LIKE :searchPattern
              ORDER BY Name ASC
              LIMIT 1
          ];

          if (!companies.isEmpty()) {
              System.debug('✅ Found company by similarity: ' + companies[0].Name + ' -> ' + companies[0].Id);
              return companies[0].Id;
          }

          // Si no existe, crearla
          Contrario__c newCompany = new Contrario__c(
              Name = companyName,
              RecordTypeId = companyRecordTypeId
          );
          insert newCompany;
          System.debug('✅ Created new company: ' + companyName + ' -> ' + newCompany.Id);

          return newCompany.Id;

      } catch (Exception e) {
          System.debug('Error en findOrCreateCompany: ' + e.getMessage());
          throw new AuraHandledException('Error al buscar o crear la empresa: ' + e.getMessage());
      }
  }
  @AuraEnabled
  public static Id findOrCreateINSS(String companyName) {
      try {
          if (String.isBlank(companyName)) {
              throw new IllegalArgumentException('El nombre de la empresa no puede estar vacío');
          }

          // Obtener el RecordType "INSS"
          Id inssRecordTypeId = Schema.SObjectType.Contrario__c
              .getRecordTypeInfosByName()
              .get('INSS')
              .getRecordTypeId();

          // Normalizar el nombre: mayúsculas, sin puntos, sin "DE"
          String normalizedInput = companyName.toUpperCase()
              .replaceAll('\\.', '')
              .replaceAll('\\s+DE\\s+', ' ')
              .replaceAll('\\s+', ' ')
              .trim();

          // Buscar todos los registros INSS
          List<Contrario__c> allINSS = [
              SELECT Id, Name
              FROM Contrario__c
              WHERE RecordTypeId = :inssRecordTypeId
          ];

          // Lista de todas las provincias españolas
          List<String> provinces = new List<String>{
              'ALAVA', 'ALBACETE', 'ALICANTE', 'ALMERIA', 'ASTURIAS', 'AVILA',
              'BADAJOZ', 'BALEARES', 'BARCELONA', 'BURGOS', 'CACERES', 'CADIZ',
              'CANTABRIA', 'CASTELLON', 'CIUDAD REAL', 'CORDOBA', 'CUENCA',
              'GIRONA', 'GERONA', 'GRANADA', 'GUADALAJARA', 'GUIPUZCOA', 'HUELVA',
              'HUESCA', 'JAEN', 'CORUÑA', 'RIOJA', 'PALMAS', 'LEON', 'LLEIDA',
              'LERIDA', 'LUGO', 'MADRID', 'MALAGA', 'MURCIA', 'NAVARRA', 'OURENSE',
              'ORENSE', 'PALENCIA', 'PONTEVEDRA', 'SALAMANCA', 'TENERIFE',
              'SEGOVIA', 'SEVILLA', 'SORIA', 'TARRAGONA', 'TERUEL', 'TOLEDO',
              'VALENCIA', 'VALLADOLID', 'VIZCAYA', 'ZAMORA', 'ZARAGOZA',
              'CEUTA', 'MELILLA'
          };

          // Buscar coincidencia fuzzy
          for (Contrario__c inss : allINSS) {
              String normalizedRecord = inss.Name.toUpperCase()
                  .replaceAll('\\.', '')
                  .replaceAll('\\s+DE\\s+', ' ')
                  .replaceAll('\\s+', ' ')
                  .trim();

              // Buscar por provincia
              for (String province : provinces) {
                  if (normalizedRecord.contains(province) && normalizedInput.contains(province)) {
                      return inss.Id;
                  }
              }

              // Similitud de texto
              if (normalizedRecord.contains(normalizedInput) || normalizedInput.contains(normalizedRecord)) {
                  return inss.Id;
              }
          }

          // Si no existe, crearla
          Contrario__c newCompany = new Contrario__c(
              Name = companyName,
              RecordTypeId = inssRecordTypeId
          );
          insert newCompany;

          return newCompany.Id;

      } catch (Exception e) {
          System.debug('Error en findOrCreateINSS: ' + e.getMessage());
          throw e;
      }
  }
  @AuraEnabled
  public static Id findOrCreateSentence(Map<String, Object> sentenceData, Id valorationId) {
      try {
          String sentenceNumber = (String) sentenceData.get('sentenceNumber');

          if (String.isBlank(sentenceNumber)) {
              throw new IllegalArgumentException('El número de sentencia no puede estar vacío');
          }

          // Buscar sentencia por número Y valoración
          List<Sentence__c> sentences = [
              SELECT Id, SentenceNumber__c
              FROM Sentence__c
              WHERE SentenceNumber__c = :sentenceNumber
                  AND Valoration__c = :valorationId  // SIN ACENTO - de Sentence__c
              LIMIT 1
          ];

          Sentence__c sentence;
          if (!sentences.isEmpty()) {
              sentence = sentences[0];
          } else {
              sentence = new Sentence__c(
                  SentenceNumber__c = sentenceNumber,
                  Name = sentenceNumber,
                  Valoration__c = valorationId  // SIN ACENTO - de Sentence__c
              );
          }

          // Actualizar campos de la sentencia
          if (sentenceData.containsKey('courtName')) {
              String courtName = (String) sentenceData.get('courtName');
              if (String.isNotBlank(courtName)) {
                  Id courtId = findOrCreateCourt(courtName);
                  sentence.Court__c = courtId;
              }
          }

          if (sentenceData.containsKey('sentenceDecision')) {
              sentence.SentenceDecision__c = (String) sentenceData.get('sentenceDecision');
          }

          if (sentenceData.containsKey('ratioDecidendi')) {
              sentence.RatioDecidendi__c = (String) sentenceData.get('ratioDecidendi');
          }

          if (sentenceData.containsKey('provenFact')) {
              sentence.ProvenFact__c = (String) sentenceData.get('provenFact');
          }

          upsert sentence;

          return sentence.Id;

      } catch (Exception e) {
          System.debug('Error en findOrCreateSentence: ' + e.getMessage());
          throw e;
      }
  }


  @AuraEnabled
  public static Id findOrCreateCourt(String courtName) {
      try {
          if (String.isBlank(courtName)) {
              return null;
          }

          // Obtener el RecordType "Juzgados"
          Id juzgadosRecordTypeId = Schema.SObjectType.Address__c
              .getRecordTypeInfosByName()
              .get('Juzgados')
              .getRecordTypeId();

          // Buscar juzgado por nombre
          String searchPattern = '%' + String.escapeSingleQuotes(courtName) + '%';
          List<Address__c> courts = [
              SELECT Id, Name
              FROM Address__c
              WHERE RecordTypeId = :juzgadosRecordTypeId
                  AND Name LIKE :searchPattern
              LIMIT 1
          ];

          if (!courts.isEmpty()) {
              return courts[0].Id;
          }

          // Si no existe, crearlo
          Address__c newCourt = new Address__c(
              Name = courtName,
              RecordTypeId = juzgadosRecordTypeId
          );
          insert newCourt;

          return newCourt.Id;

      } catch (Exception e) {
          System.debug('Error en findOrCreateCourt: ' + e.getMessage());
          return null;
      }
  }
    @AuraEnabled(cacheable=true)
  public static Sentence__c getSentenceById(Id sentenceId) {
      try {
          if (sentenceId == null) {
              return null;
          }
          
          return [
              SELECT Id, Name, SentenceNumber__c, Court__c, Court__r.Name,
                     SentenceDecision__c, RatioDecidendi__c, ProvenFact__c
              FROM Sentence__c
              WHERE Id = :sentenceId
              LIMIT 1
          ];

      } catch (Exception e) {
          System.debug('Error en getSentenceById: ' + e.getMessage());
          return null;
      }
  }



}