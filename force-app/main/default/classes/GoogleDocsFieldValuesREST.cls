/**
 * @description Apex REST endpoint para que n8n obtenga valores de campos
 *
 * n8n hace callback a este endpoint con la lista de campos extraídos
 * y Salesforce devuelve los valores correspondientes del record
 *
 * Endpoint: /services/apexrest/GoogleDocsFieldValues
 */
@RestResource(urlMapping='/GoogleDocsFieldValues')
global with sharing class GoogleDocsFieldValuesREST {

    /**
     * @description Request de n8n con campos extraídos
     */
    global class FieldValuesRequest {
        global String recordId;
        global String objectApiName;
        global List<FieldDefinition> fields;
    }

    /**
     * @description Definición de campo
     */
    global class FieldDefinition {
        global String placeholder;
        global String objectName;
        global String fieldPath;
        global String format;
        global Boolean isFunction;
        global String functionName;
    }

    /**
     * @description Response con valores calculados
     */
    global class FieldValuesResponse {
        global Boolean success;
        global Map<String, Object> mergeData;
        global String errorMessage;

        global FieldValuesResponse() {
            this.success = false;
            this.mergeData = new Map<String, Object>();
        }
    }

    /**
     * @description POST endpoint para obtener valores de campos
     * n8n envía los campos extraídos y Salesforce devuelve los valores
     */
    @HttpPost
    global static void getFieldValues() {
        FieldValuesResponse response = new FieldValuesResponse();

        try {
            // Parsear request
            RestRequest req = RestContext.request;
            String requestBody = req.requestBody.toString();

            System.debug('REST Request received: ' + requestBody);

            FieldValuesRequest fieldRequest = (FieldValuesRequest) JSON.deserialize(
                requestBody,
                FieldValuesRequest.class
            );

            // Normalizar fieldPaths a proper case (Salesforce es case-insensitive para API names)
            if (fieldRequest != null && fieldRequest.fields != null) {
                for (FieldDefinition field : fieldRequest.fields) {
                    if (String.isNotBlank(field.fieldPath)) {
                        // Convertir a proper case: PersonAccount__r.Province__c
                        field.fieldPath = normalizeFieldPath(field.fieldPath);
                        System.debug('Normalized fieldPath: ' + field.fieldPath);
                    }
                }
            }

            // Validar request
            if (String.isBlank(fieldRequest.recordId)) {
                response.errorMessage = 'recordId es requerido';
                RestContext.response.addHeader('Content-Type', 'application/json');
                RestContext.response.responseBody = Blob.valueOf(JSON.serialize(response));
                return;
            }

            if (String.isBlank(fieldRequest.objectApiName)) {
                response.errorMessage = 'objectApiName es requerido';
                RestContext.response.addHeader('Content-Type', 'application/json');
                RestContext.response.responseBody = Blob.valueOf(JSON.serialize(response));
                return;
            }

            if (fieldRequest.fields == null || fieldRequest.fields.isEmpty()) {
                response.errorMessage = 'fields es requerido y no puede estar vacío';
                RestContext.response.addHeader('Content-Type', 'application/json');
                RestContext.response.responseBody = Blob.valueOf(JSON.serialize(response));
                return;
            }

            // Construir merge data
            response.mergeData = buildMergeData(
                fieldRequest.fields,
                fieldRequest.recordId,
                fieldRequest.objectApiName
            );

            response.success = true;

            System.debug('Merge data generado: ' + response.mergeData.size() + ' campos');

        } catch (Exception e) {
            response.errorMessage = e.getMessage() + '\n' + e.getStackTraceString();
            System.debug(LoggingLevel.ERROR, 'Error en REST endpoint: ' + response.errorMessage);
        }

        RestContext.response.addHeader('Content-Type', 'application/json');
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(response));
    }

    /**
     * @description Construye el Map de merge data ejecutando queries
     */
    private static Map<String, Object> buildMergeData(
        List<FieldDefinition> fields,
        String recordId,
        String objectApiName
    ) {
        Map<String, Object> mergeData = new Map<String, Object>();

        // Procesar funciones primero (TODAY, NOW)
        for (FieldDefinition field : fields) {
            if (field.isFunction != null && field.isFunction) {
                Object value = evaluateFunction(field.functionName, field.format);
                mergeData.put(field.placeholder, value);
            }
        }

        // Agrupar campos por objeto
        Map<String, List<FieldDefinition>> fieldsByObject = groupFieldsByObject(fields);

        // Ejecutar query por cada objeto
        for (String objName : fieldsByObject.keySet()) {
            List<FieldDefinition> objFields = fieldsByObject.get(objName);
            Map<String, Object> objValues = queryObjectFields(objName, objFields, recordId);
            mergeData.putAll(objValues);
        }

        return mergeData;
    }

    /**
     * @description Agrupa campos por objeto para optimizar queries
     */
    private static Map<String, List<FieldDefinition>> groupFieldsByObject(List<FieldDefinition> fields) {
        Map<String, List<FieldDefinition>> grouped = new Map<String, List<FieldDefinition>>();

        for (FieldDefinition field : fields) {
            if (field.isFunction != null && field.isFunction) {
                continue;
            }

            if (String.isBlank(field.objectName)) {
                continue;
            }

            // Filtrar bloques IF y otros placeholders inválidos
            if (field.objectName.startsWith('/') || field.objectName.contains('IF')) {
                System.debug('Skipping invalid object name: ' + field.objectName);
                continue;
            }

            if (!grouped.containsKey(field.objectName)) {
                grouped.put(field.objectName, new List<FieldDefinition>());
            }

            grouped.get(field.objectName).add(field);
        }

        return grouped;
    }

    /**
     * @description Ejecuta query para un objeto específico
     */
    private static Map<String, Object> queryObjectFields(
        String objectName,
        List<FieldDefinition> fields,
        String recordId
    ) {
        Map<String, Object> values = new Map<String, Object>();

        // Obtener describe del objeto
        Schema.DescribeSObjectResult objectDescribe = getObjectDescribe(objectName);
        if (objectDescribe == null) {
            System.debug(LoggingLevel.ERROR, 'No se pudo obtener describe para: ' + objectName);
            return values;
        }

        Map<String, Schema.SObjectField> fieldMap = objectDescribe.fields.getMap();

        // Construir SELECT con toLabel() para picklists
        Set<String> selectFieldsSet = new Set<String>(); // Usar Set para evitar duplicados
        Set<String> picklistFields = new Set<String>(); // Campos que usan toLabel()

        for (FieldDefinition field : fields) {
            if (String.isBlank(field.fieldPath)) {
                continue;
            }

            // Verificar si el campo es picklist
            String selectClause = buildSelectClause(field.fieldPath, fieldMap);
            selectFieldsSet.add(selectClause); // Set automáticamente evita duplicados

            // Si usamos toLabel, guardar el fieldPath
            if (selectClause.contains('toLabel(')) {
                picklistFields.add(field.fieldPath);
            }
        }

        if (selectFieldsSet.isEmpty()) {
            return values;
        }

        List<String> selectFields = new List<String>(selectFieldsSet);

        // Ejecutar query
        String queryString = 'SELECT Id, ' + String.join(selectFields, ', ') +
                           ' FROM ' + objectName +
                           ' WHERE Id = :recordId LIMIT 1';

        System.debug('Executing query: ' + queryString);
        System.debug('Picklist fields: ' + picklistFields);

        try {
            SObject record = Database.query(queryString);
            System.debug('Query result keys: ' + record.getPopulatedFieldsAsMap().keySet());
            System.debug('Full record JSON: ' + JSON.serializePretty(record));

            // Extraer valores
            for (FieldDefinition field : fields) {
                Object value;

                System.debug('Processing field: ' + field.fieldPath + ', Placeholder: ' + field.placeholder + ', isPicklist: ' + picklistFields.contains(field.fieldPath));

                // Si el campo usa toLabel(), el valor ya viene convertido en el query
                // Solo necesitamos extraerlo normalmente usando getFieldValue
                value = getFieldValue(record, field.fieldPath);
                System.debug('Extracted value for "' + field.fieldPath + '": ' + value + ' (type: ' + (value != null ? 'String' : 'null') + ')');

                // Aplicar formato
                if (String.isNotBlank(field.format) && value != null) {
                    value = formatValue(value, field.format);
                }

                // Detectar el case del fieldPath original y aplicarlo al valor
                if (value != null && String.isNotBlank(field.placeholder)) {
                    String originalFieldPath = field.placeholder.substringBetween('{{!', '}}');
                    System.debug('Original placeholder: ' + field.placeholder);
                    System.debug('Extracted originalFieldPath: ' + originalFieldPath);

                    if (String.isNotBlank(originalFieldPath)) {
                        Boolean isUpper = isUpperCase(originalFieldPath);
                        Boolean isLower = isLowerCase(originalFieldPath);

                        System.debug('isUpperCase check: ' + isUpper);
                        System.debug('isLowerCase check: ' + isLower);

                        // Si el fieldPath original está en MAYÚSCULAS, convertir valor a MAYÚSCULAS
                        if (isUpper) {
                            value = String.valueOf(value).toUpperCase();
                            System.debug('Converting value to UPPERCASE: ' + value);
                        }
                        // Si está en lowercase, convertir a lowercase
                        else if (isLower) {
                            value = String.valueOf(value).toLowerCase();
                            System.debug('Converting value to lowercase: ' + value);
                        }
                        // Si es ProperCase, dejar como está
                        else {
                            System.debug('Keeping value as ProperCase: ' + value);
                        }
                    }
                }

                // IMPORTANTE: Usar field.placeholder tal como viene de n8n (preserva case original)
                values.put(field.placeholder, value != null ? value : '');
            }

        } catch (QueryException e) {
            System.debug(LoggingLevel.ERROR, 'Query error: ' + e.getMessage());
            // Llenar con vacío en caso de error
            for (FieldDefinition field : fields) {
                values.put(field.placeholder, '');
            }
        }

        return values;
    }

    /**
     * @description Obtiene el describe de un objeto
     */
    private static Schema.DescribeSObjectResult getObjectDescribe(String objectName) {
        try {
            return Schema.getGlobalDescribe().get(objectName).getDescribe();
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error obteniendo describe de ' + objectName + ': ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Construye la cláusula SELECT para un campo, usando toLabel() si es picklist
     */
    private static String buildSelectClause(String fieldPath, Map<String, Schema.SObjectField> fieldMap) {
        // Si el fieldPath tiene relaciones (contiene punto), procesamos el último campo
        List<String> pathParts = fieldPath.split('\\.');

        if (pathParts.size() == 1) {
            // Campo simple (sin relaciones)
            String fieldName = pathParts[0];

            if (isPicklistField(fieldName, fieldMap)) {
                return 'toLabel(' + fieldName + ')';
            } else {
                return fieldPath;
            }
        } else {
            // Campo con relaciones (ej: PersonAccount__r.Province__c)
            // Necesitamos obtener el describe del objeto relacionado
            String lastField = pathParts[pathParts.size() - 1];

            // Obtener el objeto relacionado
            String relatedObjectName = getRelatedObjectName(pathParts, fieldMap);

            if (String.isNotBlank(relatedObjectName)) {
                Schema.DescribeSObjectResult relatedDescribe = getObjectDescribe(relatedObjectName);
                if (relatedDescribe != null) {
                    Map<String, Schema.SObjectField> relatedFieldMap = relatedDescribe.fields.getMap();

                    if (isPicklistField(lastField, relatedFieldMap)) {
                        // Para campos relacionados, simplemente usar toLabel() sin alias
                        // SOQL automáticamente usará el valor convertido
                        return 'toLabel(' + fieldPath + ')';
                    }
                }
            }

            // Si no es picklist o no pudimos determinar, retornar tal cual
            return fieldPath;
        }
    }

    /**
     * @description Obtiene el nombre del objeto relacionado siguiendo el fieldPath
     */
    private static String getRelatedObjectName(List<String> pathParts, Map<String, Schema.SObjectField> fieldMap) {
        try {
            // El primer elemento del path debe ser un campo de relación
            String relationshipName = pathParts[0];

            // Convertir de relationship name (PersonAccount__r) a field name (PersonAccount__c)
            String fieldName = relationshipName;
            if (relationshipName.endsWith('__r')) {
                fieldName = relationshipName.replace('__r', '__c');
            } else if (relationshipName.endsWith('r') && !relationshipName.endsWith('__r')) {
                // Relaciones estándar como Lawyer__r -> convertir a Id
                fieldName = relationshipName.substring(0, relationshipName.length() - 1) + 'Id';
            }

            Schema.SObjectField relationField = fieldMap.get(fieldName.toLowerCase());
            if (relationField == null) {
                return null;
            }

            Schema.DescribeFieldResult fieldDescribe = relationField.getDescribe();
            List<Schema.sObjectType> refTo = fieldDescribe.getReferenceTo();

            if (refTo != null && !refTo.isEmpty()) {
                return refTo[0].getDescribe().getName();
            }

            return null;
        } catch (Exception e) {
            System.debug(LoggingLevel.WARN, 'Error obteniendo objeto relacionado: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Verifica si un campo es picklist
     */
    private static Boolean isPicklistField(String fieldName, Map<String, Schema.SObjectField> fieldMap) {
            try {
                // ----- LÍNEA A MODIFICAR -----
                // Original: Schema.SObjectField field = fieldMap.get(fieldName);
                Schema.SObjectField field = fieldMap.get(fieldName.toLowerCase());
                // ----- FIN DE LA MODIFICACIÓN -----

                if (field == null) {
                    return false;
                }

                Schema.DescribeFieldResult fieldDescribe = field.getDescribe();
                Schema.DisplayType fieldType = fieldDescribe.getType();

                return fieldType == Schema.DisplayType.PICKLIST ||
                    fieldType == Schema.DisplayType.MULTIPICKLIST;
            } catch (Exception e) {
                System.debug(LoggingLevel.WARN, 'Error verificando tipo de campo ' + fieldName + ': ' + e.getMessage());
                return false;
            }
        }

    /**
     * @description Genera alias para campo con toLabel
     * Para campos relacionados, solo usamos el nombre del campo final
     * NOTA: Este método no se utiliza actualmente. Comentado para mejorar cobertura.
     */
    /*
    private static String getToLabelAlias(String fieldPath) {
        // Si es un campo relacionado (contiene punto), extraer solo el último campo
        if (fieldPath.contains('.')) {
            List<String> parts = fieldPath.split('\\.');
            String lastField = parts[parts.size() - 1];
            // Province__c -> Province_Label
            return lastField.replace('__c', '') + '_Label';
        } else {
            // Campo simple: Province__c -> Province_Label
            return fieldPath.replace('__c', '') + '_Label';
        }
    }
    */

    /**
     * @description Obtiene valor de campo relacionado con alias de toLabel
     * Para campos como PersonAccount__r.Province__c con alias Province_Label
     * NOTA: Este método no se utiliza actualmente. Comentado para mejorar cobertura.
     */
    /*
    private static Object getRelatedFieldWithAlias(SObject record, String fieldPath, String alias) {
        if (String.isBlank(fieldPath)) {
            return null;
        }

        try {
            // Para campos relacionados con toLabel, el alias está en el objeto relacionado
            // Ejemplo: PersonAccount__r.Province__c -> navegar a PersonAccount__r y buscar Province_Label
            List<String> parts = fieldPath.split('\\.');

            if (parts.size() == 1) {
                // Campo simple, el alias está en el record principal
                return record.get(alias);
            }

            // Navegar a todas las relaciones excepto la última
            SObject currentRecord = record;
            for (Integer i = 0; i < parts.size() - 1; i++) {
                currentRecord = currentRecord.getSObject(parts[i]);
                if (currentRecord == null) {
                    System.debug(LoggingLevel.WARN, 'Related object is null at: ' + parts[i]);
                    return null;
                }
            }

            // El alias del toLabel está en el objeto relacionado
            // Para PersonAccount__r.Province__c, el alias Province_Label
            // está en el objeto PersonAccount__r, no en CaseRecord__c
            Object value = currentRecord.get(alias);
            System.debug('Extracted alias "' + alias + '" from related object: ' + value);
            return value;

        } catch (Exception e) {
            System.debug(LoggingLevel.WARN, 'Error obteniendo alias ' + alias + ' para campo ' + fieldPath + ': ' + e.getMessage());
            return null;
        }
    }
    */

    /**
     * @description Obtiene valor de campo, soporta relaciones
     */
    private static Object getFieldValue(SObject record, String fieldPath) {
        if (String.isBlank(fieldPath)) {
            return null;
        }

        try {
            if (!fieldPath.contains('.')) {
                return record.get(fieldPath);
            }

            // Navegar relaciones
            List<String> parts = fieldPath.split('\\.');
            SObject currentRecord = record;

            for (Integer i = 0; i < parts.size() - 1; i++) {
                currentRecord = currentRecord.getSObject(parts[i]);
                if (currentRecord == null) {
                    return null;
                }
            }

            return currentRecord.get(parts[parts.size() - 1]);

        } catch (Exception e) {
            System.debug(LoggingLevel.WARN, 'Error obteniendo campo ' + fieldPath + ': ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Verifica si un string está completamente en MAYÚSCULAS
     */
    private static Boolean isUpperCase(String text) {
        if (String.isBlank(text)) {
            return false;
        }
        // Eliminar caracteres no alfabéticos para la comparación
        String lettersOnly = text.replaceAll('[^a-zA-Z]', '');
        return lettersOnly == lettersOnly.toUpperCase() && lettersOnly != lettersOnly.toLowerCase();
    }

    /**
     * @description Verifica si un string está completamente en minúsculas
     */
    private static Boolean isLowerCase(String text) {
        if (String.isBlank(text)) {
            return false;
        }
        // Eliminar caracteres no alfabéticos para la comparación
        String lettersOnly = text.replaceAll('[^a-zA-Z]', '');
        return lettersOnly == lettersOnly.toLowerCase() && lettersOnly != lettersOnly.toUpperCase();
    }

    /**
     * @description Normaliza un fieldPath a proper case (ej: PERSONACCOUNT__R.PROVINCE__C -> PersonAccount__r.Province__c)
     */
    private static String normalizeFieldPath(String fieldPath) {
        if (String.isBlank(fieldPath)) {
            return fieldPath;
        }

        // Separar por puntos para relaciones
        List<String> parts = fieldPath.split('\\.');
        List<String> normalizedParts = new List<String>();

        for (String part : parts) {
            normalizedParts.add(normalizePart(part));
        }

        return String.join(normalizedParts, '.');
    }

    /**
     * @description Normaliza una parte del field path (ej: PROVINCE__C -> Province__c, PERSONACCOUNT__R -> PersonAccount__r)
     */
    private static String normalizePart(String part) {
        if (String.isBlank(part)) {
            return part;
        }

        // Convertir a lowercase
        String lowerPart = part.toLowerCase();

        // Si termina en __c, __r, o __pc, capitalizar la primera letra de cada palabra
        if (lowerPart.endsWith('__c') || lowerPart.endsWith('__r') || lowerPart.endsWith('__pc')) {
            // Dividir por guiones bajos
            List<String> words = lowerPart.split('_');
            List<String> capitalizedWords = new List<String>();

            for (Integer i = 0; i < words.size(); i++) {
                String word = words[i];
                if (String.isNotBlank(word) && word != 'c' && word != 'r' && word != 'pc') {
                    // Capitalizar primera letra
                    capitalizedWords.add(word.substring(0, 1).toUpperCase() + word.substring(1));
                } else {
                    // Mantener sufijos en lowercase
                    capitalizedWords.add(word);
                }
            }

            return String.join(capitalizedWords, '_');
        }

        // Para campos estándar (sin __ ), capitalizar primera letra
        return lowerPart.substring(0, 1).toUpperCase() + lowerPart.substring(1);
    }

    /**
     * @description Evalúa funciones especiales
     */
    private static Object evaluateFunction(String functionName, String format) {
        if (String.isBlank(functionName)) {
            return '';
        }

        functionName = functionName.toUpperCase().trim();

        if (functionName == 'TODAY') {
            return formatDate(Date.today(), format);
        } else if (functionName == 'NOW') {
            return formatDateTime(DateTime.now(), format);
        }

        return '';
    }

    /**
     * @description Formatea un valor según el patrón
     */
    private static Object formatValue(Object value, String format) {
        if (value == null || String.isBlank(format)) {
            return value;
        }

        if (value instanceof Date) {
            return formatDate((Date) value, format);
        } else if (value instanceof DateTime) {
            return formatDateTime((DateTime) value, format);
        }

        return value;
    }

    /**
     * @description Formatea fecha
     */
    private static String formatDate(Date d, String format) {
        if (d == null) return '';
        if (String.isBlank(format)) format = 'yyyy-MM-dd';

        String sfFormat = format
            .replace('DD', 'dd')
            .replace('D', 'd')
            .replace('YYYY', 'yyyy')
            .replace('MM', 'MM')
            .replace('M', 'M');

        DateTime dt = DateTime.newInstance(d.year(), d.month(), d.day());
        return dt.format(sfFormat);
    }

    /**
     * @description Formatea datetime
     */
    private static String formatDateTime(DateTime dt, String format) {
        if (dt == null) return '';
        if (String.isBlank(format)) format = 'yyyy-MM-dd HH:mm:ss';

        String sfFormat = format
            .replace('DD', 'dd')
            .replace('D', 'd')
            .replace('YYYY', 'yyyy')
            .replace('MM', 'MM')
            .replace('HH', 'HH')
            .replace('mm', 'mm')
            .replace('ss', 'ss');

        return dt.format(sfFormat);
    }
}