/**
 * @description Servicio simplificado para procesar templates de Google Docs con n8n
 *
 * Flujo simplificado:
 * 1. Screen Flow invoca generateDocument()
 * 2. Apex envía templateId + recordId a n8n (UN SOLO webhook)
 * 3. n8n hace TODO:
 *    - Obtiene Google Doc
 *    - LLM extrae campos
 *    - Callback a Apex REST para obtener valores
 *    - Hace merge en Google Docs
 *    - Devuelve URL del documento
 * 4. Apex guarda DocumentTypification__c
 */
public without sharing class GoogleDocsTemplateService {

    // Configuración de endpoint único de n8n
    private static final String N8N_GENERATE_ENDPOINT = 'callout:N8N_Webhook/generate-document';

    /**
     * @description Request simplificado para generar documento
     */
    public class GenerateDocumentRequest {
        @InvocableVariable(required=true label='Template ID (Google Doc ID)')
        public String templateId;

        @InvocableVariable(required=true label='Record ID')
        public String recordId;

        @InvocableVariable(required=true label='Object API Name')
        public String objectApiName;

        @InvocableVariable(required=false label='Document Name')
        public String documentName;

        @InvocableVariable(required=false label='Case Record ID (for DocumentTypification)')
        public String caseRecordId;

        @InvocableVariable(required=false label='Template Label')
        public String templateLabel;

        @InvocableVariable(required=false label='Lastname Field Path')
        public String lastnameFieldPath;
    }

    /**
     * @description Response con el documento generado
     */
    public class GenerateDocumentResponse {
        @InvocableVariable(label='Success')
        public Boolean success;

        @InvocableVariable(label='Document URL')
        public String documentUrl;

        @InvocableVariable(label='Document ID')
        public String documentId;

        @InvocableVariable(label='DocumentTypification ID')
        public String documentTypificationId;

        @InvocableVariable(label='Error Message')
        public String errorMessage;
    }

    /**
     * @description Definición de campo extraído por n8n
     */
    public class FieldDefinition {
        public String placeholder;
        public String objectName;
        public String fieldPath;
        public String format;
        public Boolean isFunction;
        public String functionName;
    }

    /**
     * @description Response de n8n con campos extraídos
     */
    public class N8nFieldsResponse {
        public String templateId;
        public List<FieldDefinition> fields;
    }

    // ========== MÉTODO PRINCIPAL SIMPLIFICADO ==========

    /**
     * @description Método invocable único y simplificado
     * Envía templateId + recordId a n8n
     * n8n hace TODO y devuelve el documento generado
     * Luego guarda DocumentTypification__c
     */
    @InvocableMethod(
        label='Generate Document from Template'
        description='Genera documento desde template de Google Docs via n8n'
        callout=true
    )
    public static List<GenerateDocumentResponse> generateDocument(List<GenerateDocumentRequest> requests) {
        List<GenerateDocumentResponse> responses = new List<GenerateDocumentResponse>();

        for (GenerateDocumentRequest request : requests) {
            responses.add(processDocumentGeneration(request));
        }

        return responses;
    }

    /**
     * @description Procesa la generación del documento
     */
    private static GenerateDocumentResponse processDocumentGeneration(GenerateDocumentRequest request) {
        GenerateDocumentResponse response = new GenerateDocumentResponse();

        try {
            // 1. Construir nombre dinámico del documento
            if (String.isBlank(request.documentName)) {
                request.documentName = buildDocumentName(request);
            }

            // 2. Llamar a n8n con templateId + recordId
            System.debug('Enviando solicitud a n8n...');
            System.debug('Template: ' + request.templateId);
            System.debug('Record: ' + request.recordId);
            System.debug('Document Name: ' + request.documentName);

            response = callN8nGenerateDocument(request);

            if (!response.success) {
                return response;
            }

            // 3. Crear DocumentTypification__c si se especificó caseRecordId
            System.debug('=== Checking DocumentTypification creation ===');
            System.debug('request.caseRecordId: ' + request.caseRecordId);
            System.debug('response.documentUrl: ' + response.documentUrl);
            System.debug('response.documentId: ' + response.documentId);
            System.debug('response.success: ' + response.success);

            if (String.isNotBlank(request.caseRecordId) && String.isNotBlank(response.documentUrl)) {
                System.debug('Creating DocumentTypification...');
                String docTypificationId = createDocumentTypification(
                    request.caseRecordId,
                    response.documentId,
                    response.documentUrl,
                    request.documentName,
                    request.templateLabel
                );
                response.documentTypificationId = docTypificationId;
                System.debug('DocumentTypification creado exitosamente: ' + docTypificationId);
            }

            System.debug('Documento generado exitosamente: ' + response.documentUrl);

        } catch (Exception e) {
            response.success = false;
            response.errorMessage = e.getMessage() + '\n' + e.getStackTraceString();
            System.debug(LoggingLevel.ERROR, 'Error generando documento: ' + response.errorMessage);
        }

        return response;
    }

    /**
     * @description Llama a n8n para generar el documento (workflow completo)
     * n8n hace: extract fields → callback a SF → merge → return doc
     */
    private static GenerateDocumentResponse callN8nGenerateDocument(GenerateDocumentRequest request) {
        GenerateDocumentResponse response = new GenerateDocumentResponse();

        // Obtener la URL base de Salesforce para el callback
        String salesforceBaseUrl = URL.getOrgDomainUrl().toExternalForm();

        Map<String, Object> requestBody = new Map<String, Object>{
            'templateId' => request.templateId,
            'recordId' => request.recordId,
            'objectApiName' => request.objectApiName,
            'documentName' => String.isNotBlank(request.documentName)
                ? request.documentName
                : 'Documento ' + DateTime.now().format('yyyy-MM-dd HH:mm'),
            'salesforceCallbackUrl' => salesforceBaseUrl + '/services/apexrest/GoogleDocsFieldValues'
        };

        HttpRequest req = new HttpRequest();
        req.setEndpoint(N8N_GENERATE_ENDPOINT);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(requestBody));
        req.setTimeout(120000); // 2 minutos

        System.debug('Request body: ' + JSON.serialize(requestBody));

        Http http = new Http();
        HttpResponse res = http.send(req);

        System.debug('n8n response status: ' + res.getStatusCode());
        System.debug('n8n response body: ' + res.getBody());

        if (res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
            Object responseObj = JSON.deserializeUntyped(res.getBody());
            Map<String, Object> responseData;

            // n8n puede devolver array o objeto
            if (responseObj instanceof List<Object>) {
                List<Object> responseList = (List<Object>) responseObj;
                if (!responseList.isEmpty()) {
                    responseData = (Map<String, Object>) responseList[0];
                } else {
                    response.success = false;
                    response.errorMessage = 'n8n devolvió array vacío';
                    return response;
                }
            } else {
                responseData = (Map<String, Object>) responseObj;
            }

            response.success = (Boolean) responseData.get('success');
            response.documentUrl = (String) responseData.get('documentUrl');
            response.documentId = (String) responseData.get('documentId');

        } else {
            response.success = false;
            response.errorMessage = 'Error en n8n: ' + res.getBody();
        }

        return response;
    }

    /**
     * @description Construye el nombre dinámico del documento
     * Formato: [Template Label] + [Lastname] + [dd/mm/yyyy]
     */
    private static String buildDocumentName(GenerateDocumentRequest request) {
        List<String> nameParts = new List<String>();

        // 1. Añadir Template Label si está disponible
        if (String.isNotBlank(request.templateLabel)) {
            nameParts.add(request.templateLabel);
        }

        // 2. Obtener Lastname si hay caseRecordId
        if (String.isNotBlank(request.caseRecordId)) {
            String lastname = getLastnameFromCase(request.caseRecordId);
            if (String.isNotBlank(lastname)) {
                nameParts.add(lastname);
            }
        }

        // 3. Añadir fecha en formato dd/mm/yyyy
        Date today = Date.today();
        String formattedDate = String.valueOf(today.day()).leftPad(2, '0') + '/' +
                             String.valueOf(today.month()).leftPad(2, '0') + '/' +
                             String.valueOf(today.year());
        nameParts.add(formattedDate);

        // Construir nombre final
        String finalName = String.join(nameParts, ' - ');
        System.debug('Nombre documento construido: ' + finalName);
        return finalName;
    }

    /**
     * @description Obtiene el LastName del Account relacionado al CaseRecord
     */
    @TestVisible
    private static String getLastnameFromCase(String caseRecordId) {
        try {
            // Obtener Cliente__c del CaseRecord
            SObject caseRecord = Database.query('SELECT Id, Cliente__c FROM CaseRecord__c WHERE Id = :caseRecordId LIMIT 1');
            String clienteId = (String) caseRecord.get('Cliente__c');

            if (String.isBlank(clienteId)) {
                return null;
            }

            // Obtener LastName del Account
            SObject account = Database.query('SELECT LastName FROM Account WHERE Id = :clienteId LIMIT 1');
            Object lastnameValue = account.get('LastName');

            return lastnameValue != null ? String.valueOf(lastnameValue) : null;

        } catch (Exception e) {
            System.debug(LoggingLevel.WARN, 'Error obteniendo lastname: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Crea un registro DocumentTypification__c
     */
    @TestVisible
    private static String createDocumentTypification(
        String caseRecordId,
        String googleDocId,
        String googleDocUrl,
        String documentName,
        String templateLabel
    ) {
        try {
            System.debug('=== Creating DocumentTypification Record ===');
            System.debug('CaseRecord__c: ' + caseRecordId);
            System.debug('Type__c: Escrito');
            System.debug('GoogleDocId__c: ' + googleDocId);
            System.debug('GoogleDocUrl__c: ' + googleDocUrl);
            System.debug('DocumentDate__c: ' + Date.today());
            System.debug('Document Name: ' + documentName);

            // Obtener Cliente__c del CaseRecord
            String query = 'SELECT Id, Cliente__c FROM CaseRecord__c WHERE Id = :caseRecordId LIMIT 1';
            System.debug('Query para obtener Cliente: ' + query);

            SObject caseRecord = Database.query(query);
            String clienteId = (String) caseRecord.get('Cliente__c');

            System.debug('Cliente__c obtenido: ' + clienteId);

            if (String.isBlank(clienteId)) {
                System.debug(LoggingLevel.ERROR, 'Cliente__c is null or blank in CaseRecord__c');
                throw new DmlException('El CaseRecord__c no tiene un Cliente__c asignado');
            }

            // Crear el registro DocumentTypification__c
            DocumentTypification__c docTypification = new DocumentTypification__c();

            docTypification.CaseRecord__c = caseRecordId;
            docTypification.Account__c = clienteId;
            docTypification.Type__c = 'Escrito';
            docTypification.Status__c = 'Validado';
            docTypification.GoogleDocId__c = googleDocId;
            docTypification.GoogleDocUrl__c = googleDocUrl;
            docTypification.DocumentDate__c = Date.today();
            docTypification.Name = documentName;

            System.debug('About to insert DocumentTypification: ' + docTypification);

            insert docTypification;

            System.debug('DocumentTypification inserted successfully with ID: ' + docTypification.Id);

            return docTypification.Id;

        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'ERROR creating DocumentTypification: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Error type: ' + e.getTypeName());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            return null;
        }
    }


}