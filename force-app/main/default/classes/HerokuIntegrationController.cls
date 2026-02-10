public with sharing class HerokuIntegrationController {
    @AuraEnabled
    public static Map<String, String> getDocumentUrls(Id accountId) {
        Map<String, String> documentUrls = new Map<String, String>();

        // Query ContentDocumentLinks related to the account
        List<ContentDocumentLink> cdlList = [
            SELECT ContentDocumentId, ContentDocument.Title
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :accountId
            ORDER BY ContentDocument.CreatedDate DESC
            LIMIT 2        
        ];

        Set<Id> contentDocumentIds = new Set<Id>();
        for (ContentDocumentLink cdl : cdlList) {
            contentDocumentIds.add(cdl.ContentDocumentId);
        }

        // Query existing ContentDistributions
        Map<Id, ContentDistribution> existingDistributions = new Map<Id, ContentDistribution>(
            [SELECT ContentDocumentId, ContentDownloadUrl
             FROM ContentDistribution
             WHERE ContentDocumentId IN :contentDocumentIds]
        );

        List<ContentDistribution> distributionsToInsert = new List<ContentDistribution>();

        // Create ContentDistributions for documents that don't have them
        for (ContentDocumentLink cdl : cdlList) {
            if (!existingDistributions.containsKey(cdl.ContentDocumentId)) {
                ContentDistribution cd = new ContentDistribution();
                cd.Name = cdl.ContentDocument.Title;

                // Query the latest ContentVersion Id for the ContentDocument
                ContentVersion cv = [SELECT Id
                                     FROM ContentVersion
                                     WHERE ContentDocumentId = :cdl.ContentDocumentId
                                     ORDER BY VersionNumber DESC
                                     LIMIT 1];
                cd.ContentVersionId = cv.Id;
                cd.PreferencesAllowOriginalDownload = true;
                cd.PreferencesAllowPDFDownload = true;
                cd.PreferencesAllowViewInBrowser = true;
                cd.PreferencesExpires = false;
                distributionsToInsert.add(cd);
            }
        }

        if (!distributionsToInsert.isEmpty()) {
            insert distributionsToInsert;
            // Add newly created distributions to the existing map
            for (ContentDistribution cd : distributionsToInsert) {
                existingDistributions.put(cd.ContentDocumentId, cd);
            }
        }

        // Map ContentDocumentId to ContentDownloadUrl
        Map<Id, String> docIdToUrlMap = new Map<Id, String>();
        for (ContentDistribution cd : existingDistributions.values()) {
            docIdToUrlMap.put(cd.ContentDocumentId, cd.ContentDownloadUrl);
        }

        // Assign URLs to appropriate keys based on document titles
        for (ContentDocumentLink cdl : cdlList) {
            String title = cdl.ContentDocument.Title;
            if (title == 'vida_laboral' && docIdToUrlMap.containsKey(cdl.ContentDocumentId)) {
                documentUrls.put('vidaLaboral', docIdToUrlMap.get(cdl.ContentDocumentId));
            } else if (title == 'bases_cotizacion' && docIdToUrlMap.containsKey(cdl.ContentDocumentId)) {
                documentUrls.put('basesCotizacion', docIdToUrlMap.get(cdl.ContentDocumentId));
            }
        }

        return documentUrls;
    }   

    @AuraEnabled
    public static String sendDataToHeroku(String causativeDate, String accountId, String valoracionId, String vidaLaboralUrl, String basesCotizacionUrl) {
        // Convert accountId to Id
        Id accountIdConverted = Id.valueOf(accountId);
    
        // Convert the date to dd/MM/yyyy format
        // Parse the causativeDate string into a Date object
        Date dateValue = Date.valueOf(causativeDate);

        // Convert Date to DateTime by setting the time to midnight
        DateTime dateTimeValue = DateTime.newInstance(dateValue, Time.newInstance(0, 0, 0, 0));

        // Format the DateTime into the desired string format
        String formattedDate = dateTimeValue.format('dd/MM/yyyy');
    
        // Construct the data to send
        Map<String, Object> dataToSend = new Map<String, Object>{
            'causative_date' => formattedDate,
            'account_id' => accountIdConverted,
            'life_labor_url' => vidaLaboralUrl,
            'cotization_url' => basesCotizacionUrl
        };
    
        // Convert the map to JSON
        String jsonData = JSON.serialize(dataToSend);
        System.debug('JSON Data Being Sent: ' + jsonData);
    
        // Configure the HTTP callout
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint('https://calculoip-1987618f24f6.herokuapp.com/process');
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setBody(jsonData);
    
        try {
            HttpResponse response = http.send(request);
            String responseBody = response.getBody();
            System.debug('Response Status: ' + response.getStatus());
            System.debug('Response Body: ' + responseBody);
    
            if (response.getStatusCode() == 200) {
                // Process the response if necessary
                // Call the method to create the record in Pension__c
                createPensionRecord(responseBody, accountIdConverted, valoracionId);
    
                return 'Datos enviados exitosamente a Heroku.';
            } else {
                // Handle errors in the response
                throw new AuraHandledException('Error al enviar datos a Heroku: ' + response.getStatus() + ' - ' + responseBody);
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error al realizar la llamada HTTP: ' + e.getMessage());
        }
    }
    
        // Función para crear el registro en Pension__c
    
    public static void createPensionRecord(String response, Id accountId, Id valoracionId) {
        System.debug('### Creando registro en Pension__c basado en respuesta de Heroku.');

        Account account = [SELECT Id, Name FROM Account WHERE Id = :accountId];

        // Query the first Contact associated with the Account
        List<Contact> contacts = [SELECT Id, LastName FROM Contact WHERE AccountId = :accountId LIMIT 1];
    
        String contactLastName = '';
        if (!contacts.isEmpty()) {
            contactLastName = contacts[0].LastName;
        } else {
            // Handle the case where no contacts are found
            contactLastName = 'No Contact';
        }
    
        try {
            Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response);

            if (Schema.sObjectType.Pension__c.isCreateable()) {
                Pension__c newPension = new Pension__c();

                newPension.Account__c = accountId;
                newPension.NASS__c = (String) responseData.get('nass');
                newPension.DNI__c = (String) responseData.get('dni');
                newPension.Fecha_de_efectos__c = Date.valueOf((String) responseData.get('fecha_efectos'));
                newPension.Fecha_del_informe__c = Date.valueOf((String) responseData.get('fecha_informe'));
                newPension.Dias_Cotizados_VL__c = (Integer) responseData.get('dias_cotizados_VL');
                newPension.Dias_Cotizados_clculo__c = (Integer) responseData.get('dias_cotizados');
                newPension.Das_Cotizados_ltimos_10__c = (Integer) responseData.get('dias_cotizados_10');
                newPension.Carencia_General__c = (Integer) responseData.get('carencia_general');
                newPension.Carencia_Especfica__c = (Integer) responseData.get('carencia_especifica');
                newPension.Cumple_Carencia_General__c = (Boolean) responseData.get('cumple_carencia_general');
                newPension.Cumple_Carencia_Especifica__c = (Boolean) responseData.get('cumple_carencia_especifica');
                newPension.Cumple_Requisito_Cotizacion__c = (Boolean) responseData.get('cumple_requisito_cotizacion');
                newPension.Situacin_Laboral_HC__c = (String) responseData.get('situacion_laboral_HC');
                newPension.Situacin_Laboral_Fecha_informe__c = (String) responseData.get('situacion_laboral_FI');
                newPension.Base_Reguladora__c = (Decimal) responseData.get('base_reguladora');
                newPension.Suma_de_Bases__c = (Decimal) responseData.get('suma_bases');
                newPension.Porcentaje_Aplicable__c = (Decimal) responseData.get('porcentaje_aplicable');
                newPension.Regimen_SS__c = (String) responseData.get('regimen');
                newPension.Pension_GI__c = (Decimal) responseData.get('GI');
                newPension.Pension_IPA__c = (Decimal) responseData.get('IPA');
                newPension.Pension_IPT__c = (Decimal) responseData.get('IPT');
                newPension.Ganancia_GI__c = (Decimal) responseData.get('GananciaGI');
                newPension.Ganancia_IPA__c = (Decimal) responseData.get('GananciaIPA');
                newPension.Ganancia_IPT__c = (Decimal) responseData.get('GananciaIPT');
                newPension.Meses_hasta_EJO__c = (Integer) responseData.get('monts_ejo');
                newPension.Drive_URL__c = (String) responseData.get('drive_file_url');
                newPension.Valoracion__c = valoracionId;

                // Cambiar el Name de Pension__c a "fecha_hecho_causante + lastname de la cuenta"
                String causativeDate = (String) responseData.get('fecha_efectos');
                Date causativeDateAsDate = Date.valueOf(causativeDate);
                // Extraer día, mes y año de la fecha
                String day = String.valueOf(causativeDateAsDate.day());
                String month = String.valueOf(causativeDateAsDate.month());
                String year = String.valueOf(causativeDateAsDate.year());

                // Formatear la fecha como 'dd/MM/yyyy'
                String formattedCausativeDate = day + '/' + month + '/' + year;
                newPension.Name = formattedCausativeDate + ' - ' + contactLastName;
                String clase = 'hola2222';

                insert newPension;
            } else {
                throw new AuraHandledException('No tienes permisos para crear registros en Pension__c.');
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error al crear el registro de Pension__c. Detalles: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static String sendDataToHerokuOnlyVida(String causativeDate, String accountId, String valoracionId, String vidaLaboralUrl) {
        // Convert accountId to Id
        Id accountIdConverted = Id.valueOf(accountId);

        // Convert the date to dd/MM/yyyy format
        Date dateValue = Date.valueOf(causativeDate);
        DateTime dateTimeValue = DateTime.newInstance(dateValue, Time.newInstance(0, 0, 0, 0));
        String formattedDate = dateTimeValue.format('dd/MM/yyyy');

        // ID de la carpeta en Google Drive (puedes moverlo a Custom Metadata si quieres parametrizar)
        String folderId = '1fhIlXLuq9Nf2szxoRfwXLzXs2cou2Amx';


        // Construir el cuerpo JSON para el endpoint /processVL
        Map<String, Object> dataToSend = new Map<String, Object>{
            'causative_date' => formattedDate,
            'account_id' => accountIdConverted,
            'life_labor_url' => vidaLaboralUrl,
            'folder_id' => folderId
        };

        String jsonData = JSON.serialize(dataToSend);
        System.debug('JSON para /processVL: ' + jsonData);

        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint('https://calculoip-1987618f24f6.herokuapp.com/processVL');
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setBody(jsonData);

        try {
            HttpResponse response = http.send(request);
            String responseBody = response.getBody();
            System.debug('Response Status (VL): ' + response.getStatus());
            System.debug('Response Body (VL): ' + responseBody);

            if (response.getStatusCode() == 200) {
                updateLaborSituationDetail(responseBody, valoracionId);
                return 'Datos de Vida Laboral enviados exitosamente a Heroku.';
            } else {
                throw new AuraHandledException('Error al enviar datos a Heroku (VL): ' + response.getStatus() + ' - ' + responseBody);
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error en llamada HTTP (VL): ' + e.getMessage());
        }
    }

    public static void updateLaborSituationDetail(String response, Id valoracionId) {
        try {
            // Parsear el JSON
            Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response);
            Map<String, Object> resultado = (Map<String, Object>) responseData.get('resultado');

            // Buscar el LaborSituationDetail__c vinculado a la valoración
            List<LaborSituationDetail__c> detalles = [
                SELECT Id, Valoracion__c 
                FROM LaborSituationDetail__c 
                WHERE Valoracion__c = :valoracionId
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            if (detalles.isEmpty()) {
                throw new AuraHandledException('No se encontró un LaborSituationDetail__c asociado a la valoración.');
            }

            LaborSituationDetail__c detalle = detalles[0];

            // Debug opcional para comprobar el valor
            System.debug('💬 cumple_carencia = ' + resultado.get('cumple_carencia'));

            // Parseo seguro de la fecha
            String fechaEJO = (String) resultado.get('EJO_fecha_final');
            Date fechaConvertida;
            if (fechaEJO != null && fechaEJO.contains('/')) {
                List<String> partes = fechaEJO.split('/');
                if (partes.size() == 3) {
                    String fechaISO = partes[2] + '-' + partes[1] + '-' + partes[0]; // yyyy-MM-dd
                    fechaConvertida = Date.valueOf(fechaISO);
                } else {
                    throw new AuraHandledException('Formato de fecha EJO no válido: ' + fechaEJO);
                }
            } else {
                throw new AuraHandledException('Formato de fecha EJO no reconocible: ' + fechaEJO);
            }

            // Actualizar campos con los datos devueltos por Heroku
            detalle.IP_Contributed_Days__c       = (Decimal) resultado.get('total_dias_ip');
            detalle.IP_Last_10y_Contributed__c   = (Decimal) resultado.get('total_dias_10');
            detalle.GeneralContributed__c        = String.valueOf(resultado.get('carencia_general'));
            detalle.SpecialContributed__c        = String.valueOf(resultado.get('carencia_especifica'));
            detalle.Meet_Contributed__c          = (Boolean) resultado.get('cumple_carencia');
            detalle.HC_Situation__c              = (String) resultado.get('sitacion_hc');
            detalle.VLDate_Situation__c          = (String) resultado.get('situacion_fi');
            detalle.EJO_Date__c                  = fechaConvertida;
            detalle.ApplicablePercentage__c      = (Decimal) resultado.get('EJO_porcentaje');
            detalle.URL_Google_Drive__c          = (String) resultado.get('drive_file_url');

            update detalle;

        } catch (Exception e) {
            throw new AuraHandledException('Error al actualizar LaborSituationDetail__c: ' + e.getMessage());
        }
    }



    @AuraEnabled
    public static String renameDocuments(Id contentDocumentId, String newFileName) {
        try {
            // Obtener la última versión del documento
            ContentVersion cv = [
                SELECT Id, Title 
                FROM ContentVersion 
                WHERE ContentDocumentId = :contentDocumentId 
                ORDER BY ContentDocument.CreatedDate DESC
                LIMIT 2        
    
            ];

            // Renombrar el archivo de acuerdo al nombre pasado
            if (newFileName == 'vida_laboral') {
                cv.Title = 'vida_laboral';
            } else if (newFileName == 'bases_cotizacion') {
                cv.Title = 'bases_cotizacion';
            }

            // Actualizar el archivo renombrado
            update cv;

            return 'Archivo renombrado exitosamente';
        } catch (Exception e) {
            throw new AuraHandledException('Error al renombrar el archivo: ' + e.getMessage());
        }
    }

    // Clase auxiliar para encapsular los parámetros de renombrado
    public class RenameDocumentRequest {
        @AuraEnabled
        public Id contentDocumentId;

        @AuraEnabled
        public String newFileName;
    }
}