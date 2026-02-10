public class DocumentExtractionParser {

      @InvocableMethod(
          label='Parse AI Response and Update Document'
          description='Parses JSON from Einstein AI and updates DocumentTypification__c'
      )
      public static List<Result> parseAndUpdate(List<Request> requests) {

          List<Result> results = new List<Result>();

          for (Request req : requests) {
              Result result = new Result();

              try {
                  System.debug('Raw JSON Response: ' + req.jsonResponse);

                  // PRIMERO: Query para obtener el DocumentTypification con Valoracion__c
                  DocumentTypification__c doc = [
                      SELECT Id, Valoracion__c
                      FROM DocumentTypification__c
                      WHERE Id = :req.documentTypificationId
                      LIMIT 1
                  ];

                  Id valorationId = doc.Valoracion__c;
                  System.debug('Valoracion__c loaded: ' + valorationId);

                  // Clean JSON - remove markdown code blocks and line numbers
                  String cleanJson = cleanJsonResponse(req.jsonResponse);
                  System.debug('Cleaned JSON: ' + cleanJson);

                  // Parse JSON response
                  Map<String, Object> extractedData =
                      (Map<String, Object>) JSON.deserializeUntyped(cleanJson);

                  // Collect sentence data
                  Map<String, Object> sentenceData = new Map<String, Object>();
                  Boolean hasSentenceData = false;

                  // Map fields dynamically
                  for (String fieldName : extractedData.keySet()) {
                      Object fieldValue = extractedData.get(fieldName);

                      // Skip metadata fields
                      if (fieldName == 'extraction_confidence' ||
                          fieldName == 'extraction_warnings') {

                          // Store these in result for logging
                          if (fieldName == 'extraction_confidence') {
                              result.confidence = String.valueOf(fieldValue);
                          }
                          if (fieldName == 'extraction_warnings') {
                              result.warnings = JSON.serialize(fieldValue);
                          }
                          continue;
                      }

                      // Skip formula fields (read-only) from Account
                      if (fieldName == 'FirstName' ||
                          fieldName == 'LastName' ||
                          fieldName == 'PersonBirthdate' ||
                          fieldName == 'FirstName__c' ||
                          fieldName == 'LastName__c') {
                          System.debug('Skipping formula/Account field: ' + fieldName);
                          continue;
                      }

                      // Skip null values
                      if (fieldValue == null) {
                          continue;
                      }

                      // Collect Sentence fields (BEFORE other processing)
                      if (fieldName == 'sentenceNumber' || fieldName == 'SentenceNumber__c') {
                          sentenceData.put('sentenceNumber', fieldValue);
                          hasSentenceData = true;
                          continue;
                      }
                      if (fieldName == 'courtName' || fieldName == 'Court__c') {
                          sentenceData.put('courtName', fieldValue);
                          continue;
                      }
                      if (fieldName == 'sentenceDecision' || fieldName == 'SentenceDecision__c') {
                          sentenceData.put('sentenceDecision', fieldValue);
                          continue;
                      }
                      if (fieldName == 'ratioDecidendi' || fieldName == 'RatioDecidendi__c') {
                          sentenceData.put('ratioDecidendi', fieldValue);
                          continue;
                      }
                      if (fieldName == 'provenFact' || fieldName == 'ProvenFact__c') {
                          sentenceData.put('provenFact', fieldValue);
                          continue;
                      }

                      // Validate Type__c against picklist values
                      if (fieldName == 'Type__c') {
                          String typeValue = String.valueOf(fieldValue);

                          // Get valid picklist values dynamically
                          Schema.DescribeFieldResult fieldDescribe = DocumentTypification__c.Type__c.getDescribe();
                          List<Schema.PicklistEntry> picklistValues = fieldDescribe.getPicklistValues();
                          Set<String> validValues = new Set<String>();
                          for (Schema.PicklistEntry entry : picklistValues) {
                              validValues.add(entry.getValue());
                          }

                          if (!validValues.contains(typeValue)) {
                              System.debug('⚠️ Invalid Type__c value: "' + typeValue + '", skipping field. User will need to fill manually.');
                              System.debug('Valid values are: ' + validValues);
                              continue; // Skip this field
                          }
                      }

                      // Handle Company lookup field (RecordType: Empresa)
                      if (fieldName == 'Company__c' || fieldName == 'company') {
                          String companyName = String.valueOf(fieldValue);
                          if (String.isNotBlank(companyName)) {
                              Id companyId = ValMainDocumentTypificationController.findOrCreateCompany(companyName);
                              doc.put('Company__c', companyId);
                          }
                          continue;
                      }

                      // Handle Organ lookup field (RecordType: INSS)
                      if (fieldName == 'Organ__c' || fieldName == 'organId') {
                          String organName = String.valueOf(fieldValue);
                          if (String.isNotBlank(organName)) {
                              Id organId = ValMainDocumentTypificationController.findOrCreateINSS(organName);
                              doc.put('Organ__c', organId);
                          }
                          continue;
                      }

                      try {
                          // Convert dates (YYYY-MM-DD format)
                          if (fieldName.endsWith('Date__c') ||
                              fieldName.endsWith('date') ||
                              fieldName.contains('Date') ||
                              fieldName == 'PersonBirthdate') {
                              String dateStr = String.valueOf(fieldValue);
                              if (String.isNotBlank(dateStr)) {
                                  doc.put(fieldName, Date.valueOf(dateStr));
                              }
                          }
                          // Convert numbers
                          else if (fieldValue instanceof Decimal ||
                                   fieldValue instanceof Integer ||
                                   fieldValue instanceof Double) {
                              doc.put(fieldName, fieldValue);
                          }
                          // Convert booleans
                          else if (fieldValue instanceof Boolean) {
                              doc.put(fieldName, fieldValue);
                          }
                          // Text fields
                          else {
                              String strValue = String.valueOf(fieldValue);
                              // Truncate if needed (Salesforce field limits)
                              if (strValue.length() > 255 &&
                                  !fieldName.contains('Description') &&
                                  !fieldName.contains('Plan') &&
                                  !fieldName.contains('Diagnostic')) {
                                  strValue = strValue.substring(0, 255);
                              }
                              doc.put(fieldName, strValue);
                          }
                      } catch (Exception fieldError) {
                          System.debug('Error mapping field ' + fieldName + ': ' + fieldError.getMessage());
                          // Continue with other fields
                      }
                  }

                  // Create/update sentence if we have data
                  if (hasSentenceData) {
                      Id sentenceId = ValMainDocumentTypificationController.findOrCreateSentence(
                          sentenceData,
                          valorationId  // Usar la variable que cargamos al inicio
                      );
                      doc.put('Sentence__c', sentenceId);
                  }

                  // Update record
                  update doc;

                  result.success = true;
                  result.message = 'Record updated successfully with ' + extractedData.size() + ' fields';
                  result.recordId = doc.Id;

                  System.debug('✅ Successfully updated DocumentTypification: ' + doc.Id);

              } catch (Exception e) {
                  result.success = false;
                  result.message = 'Error: ' + e.getMessage();
                  result.errorDetails = e.getStackTraceString();

                  System.debug('❌ Error parsing AI response: ' + e.getMessage());
                  System.debug('Stack trace: ' + e.getStackTraceString());
              }

              results.add(result);
          }

          return results;
      }

      /**
       * Clean JSON response from AI (remove markdown code blocks and line numbers)
       */
      private static String cleanJsonResponse(String jsonResponse) {
          String cleanJson = jsonResponse;

          // Remove line numbers (pattern: "1\n", "2\n", "3\n", etc.)
          cleanJson = cleanJson.replaceAll('(?m)^\\d+\\s*\\n', '');

          // Remove ```json at the beginning
          cleanJson = cleanJson.replaceFirst('^\\s*```json\\s*\\n?', '');

          // Remove ``` at the beginning (if no 'json' keyword)
          cleanJson = cleanJson.replaceFirst('^\\s*```\\s*\\n?', '');

          // Remove ``` at the end
          cleanJson = cleanJson.replaceFirst('\\n?\\s*```\\s*', '');

          // Trim whitespace
          return cleanJson.trim();
      }

      // Inner classes for Invocable
      public class Request {
          @InvocableVariable(required=true label='JSON Response from AI')
          public String jsonResponse;

          @InvocableVariable(required=true label='DocumentTypification ID')
          public Id documentTypificationId;
      }

      public class Result {
          @InvocableVariable(label='Success')
          public Boolean success;

          @InvocableVariable(label='Message')
          public String message;

          @InvocableVariable(label='Record ID')
          public Id recordId;

          @InvocableVariable(label='Extraction Confidence')
          public String confidence;

          @InvocableVariable(label='Extraction Warnings')
          public String warnings;

          @InvocableVariable(label='Error Details')
          public String errorDetails;
      }
  }