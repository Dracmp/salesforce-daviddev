@isTest
  private class DocumentExtractionParserTest {

      @testSetup
      static void setup() {
          Account acc = new Account(FirstName = 'Test', LastName = 'User');
          insert acc;

          Opportunity opp = new Opportunity(
              Name = 'Test Opportunity',
              AccountId = acc.Id,
              StageName = 'Prospecting',
              CloseDate = Date.today().addDays(30)
          );
          insert opp;

          Valoracion__c val = new Valoracion__c(Opportunity__c = opp.Id);
          insert val;

          DocumentTypification__c doc = new DocumentTypification__c(
              Name = 'Test Document',
              Valoracion__c = val.Id,
              Account__c = acc.Id,
              Type__c = 'Informe médico',
              Status__c = 'Pendiente de validar'
          );
          insert doc;

          // Crear RecordType para Address__c (Juzgados)
          // Nota: Si no existe, esto fallará. Asegúrate de que existe en tu org.
      }

      @isTest
      static void testParseAndUpdate_Success() {
          DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

          String jsonResponse = '{' +
              '"Type__c": "Informe médico",' +
              '"DocumentDate__c": "2025-08-18",' +
              '"ReportType__c":"Asistencial",' +
              '"Specialty__c": "Reumatología",' +
              '"Description__c": "Paciente presenta dolor en articulaciones",' +
              '"Plan__c": "Iniciar tratamiento con antiinflamatorios"' +
          '}';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = jsonResponse;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(1, results.size());
          System.assertEquals(true, results[0].success);
          System.assertNotEquals(null, results[0].message);
          System.assertEquals(doc.Id, results[0].recordId);

          DocumentTypification__c updatedDoc = [
              SELECT DocumentDate__c, ReportType__c, Specialty__c, Description__c, Plan__c
              FROM DocumentTypification__c
              WHERE Id = :doc.Id
          ];

          System.assertEquals(Date.valueOf('2025-08-18'), updatedDoc.DocumentDate__c);
          System.assertEquals('Asistencial', updatedDoc.ReportType__c);
          System.assertEquals('Reumatología', updatedDoc.Specialty__c);
      }

      @isTest
      static void testParseAndUpdate_WithSentence() {
          DocumentTypification__c doc = [SELECT Id, Valoracion__c FROM DocumentTypification__c LIMIT 1];

          String jsonResponse = '{' +
              '"Type__c": "Sentencia",' +
              '"DocumentDate__c": "2025-08-18",' +
              '"sentenceNumber": "123/2025",' +
              '"courtName": "Juzgado de lo Social Número 1 de Madrid",' +
              '"sentenceDecision": "Estima",' +
              '"ratioDecidendi": "Se considera procedente la solicitud",' +
              '"provenFact": "Hechos probados del caso"' +
          '}';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = jsonResponse;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(true, results[0].success, 'Expected success but got: ' + results[0].message);

          DocumentTypification__c updatedDoc = [
              SELECT Sentence__c, DocumentDate__c
              FROM DocumentTypification__c
              WHERE Id = :doc.Id
          ];

          System.assertNotEquals(null, updatedDoc.Sentence__c, 'Sentence should have been created');

          // Verificar que la sentencia se creó correctamente
          Sentence__c sentence = [
              SELECT SentenceNumber__c, Valoration__c, Court__c, SentenceDecision__c
              FROM Sentence__c
              WHERE Id = :updatedDoc.Sentence__c
          ];

          System.assertEquals('123/2025', sentence.SentenceNumber__c);
          System.assertEquals(doc.Valoracion__c, sentence.Valoration__c);
          System.assertEquals('Estima', sentence.SentenceDecision__c);
          System.assertNotEquals(null, sentence.Court__c, 'Court should have been created');
      }

      @isTest
      static void testParseAndUpdate_WithCompany() {
          DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

          String jsonResponse = '{' +
              '"Type__c": "Nómina",' +
              '"DocumentDate__c": "2025-08-18",' +
              '"Company__c": "Test Company S.L."' +
          '}';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = jsonResponse;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(true, results[0].success);

          DocumentTypification__c updatedDoc = [
              SELECT Company__c
              FROM DocumentTypification__c
              WHERE Id = :doc.Id
          ];

          System.assertNotEquals(null, updatedDoc.Company__c, 'Company should have been created');
      }

      @isTest
      static void testParseAndUpdate_WithINSS() {
          DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

          String jsonResponse = '{' +
              '"Type__c": "Resolución INSS",' +
              '"DocumentDate__c": "2025-08-18",' +
              '"Organ__c": "INSS Madrid"' +
          '}';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = jsonResponse;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(true, results[0].success);

          DocumentTypification__c updatedDoc = [
              SELECT Organ__c
              FROM DocumentTypification__c
              WHERE Id = :doc.Id
          ];

          System.assertNotEquals(null, updatedDoc.Organ__c, 'INSS organ should have been created');
      }

      @isTest
      static void testParseAndUpdate_WithMarkdown() {
          DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

          String jsonResponse = '1\n```json\n2\n{\n3\n  "Type__c": "Informe médico",\n4\n  "DocumentDate__c": "2025-08-18",\n5\n  "ReportType__c": "Asistencial"\n6\n}\n7\n```';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = jsonResponse;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(true, results[0].success);

          DocumentTypification__c updatedDoc = [
              SELECT DocumentDate__c, ReportType__c
              FROM DocumentTypification__c
              WHERE Id = :doc.Id
          ];

          System.assertEquals(Date.valueOf('2025-08-18'), updatedDoc.DocumentDate__c);
          System.assertEquals('Asistencial', updatedDoc.ReportType__c);
      }

      @isTest
      static void testParseAndUpdate_WithMetadataFields() {
          DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

          String jsonResponse = '{' +
              '"Type__c": "Informe médico",' +
              '"DocumentDate__c": "2025-08-18",' +
              '"extraction_confidence": "high",' +
              '"extraction_warnings": ["Some warning"]' +
          '}';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = jsonResponse;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(true, results[0].success);
          System.assertEquals('high', results[0].confidence);
          System.assertNotEquals(null, results[0].warnings);
      }

      @isTest
      static void testParseAndUpdate_WithNullValues() {
          DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

          String jsonResponse = '{' +
              '"Type__c": "Informe médico",' +
              '"DocumentDate__c": "2025-08-18",' +
              '"Specialty__c": null,' +
              '"Description__c": "Test description"' +
          '}';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = jsonResponse;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(true, results[0].success);

          DocumentTypification__c updatedDoc = [
              SELECT DocumentDate__c, Description__c
              FROM DocumentTypification__c
              WHERE Id = :doc.Id
          ];

          System.assertEquals(Date.valueOf('2025-08-18'), updatedDoc.DocumentDate__c);
          System.assertEquals('Test description', updatedDoc.Description__c);
      }

      @isTest
      static void testParseAndUpdate_WithLongText() {
          DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

          String longDescription = 'Este es un texto largo de descripción que simula contenido extraído por AI';
          String longPlan = 'Este es un plan de tratamiento detallado que también es largo';

          String jsonResponse = '{' +
              '"Description__c": "' + longDescription + '",' +
              '"Plan__c": "' + longPlan + '",' +
              '"DocumentDate__c": "2025-08-18"' +
          '}';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = jsonResponse;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(true, results[0].success, 'Error: ' + results[0].message + ' | ' + results[0].errorDetails);

          DocumentTypification__c updatedDoc = [
              SELECT Description__c, Plan__c
              FROM DocumentTypification__c
              WHERE Id = :doc.Id
          ];

          System.assertNotEquals(null, updatedDoc.Description__c);
          System.assertNotEquals(null, updatedDoc.Plan__c);
      }

      @isTest
      static void testParseAndUpdate_InvalidJSON() {
          DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

          String jsonResponse = 'This is not valid JSON';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = jsonResponse;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(1, results.size());
          System.assertEquals(false, results[0].success);
          System.assertNotEquals(null, results[0].message);
          System.assertNotEquals(null, results[0].errorDetails);
      }

      @isTest
      static void testParseAndUpdate_InvalidDate() {
          DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

          String jsonResponse = '{"DocumentDate__c": "invalid-date"}';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = jsonResponse;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(true, results[0].success);
      }

      @isTest
      static void testParseAndUpdate_MultipleRequests() {
          List<DocumentTypification__c> docs = [SELECT Id FROM DocumentTypification__c LIMIT 1];
          Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];
          Account acc = [SELECT Id FROM Account LIMIT 1];

          DocumentTypification__c doc2 = new DocumentTypification__c(
              Name = 'Test Document 2',
              Valoracion__c = val.Id,
              Account__c = acc.Id,
              Type__c = 'DNI',
              Status__c = 'Pendiente de validar'
          );
          insert doc2;

          String jsonResponse1 = '{"DocumentDate__c": "2025-08-18", "ReportType__c": "Asistencial"}';
          String jsonResponse2 = '{"DocumentDate__c": "2025-08-19"}';

          DocumentExtractionParser.Request request1 = new DocumentExtractionParser.Request();
          request1.jsonResponse = jsonResponse1;
          request1.documentTypificationId = docs[0].Id;

          DocumentExtractionParser.Request request2 = new DocumentExtractionParser.Request();
          request2.jsonResponse = jsonResponse2;
          request2.documentTypificationId = doc2.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request1, request2 }
          );
          Test.stopTest();

          System.assertEquals(2, results.size());
          System.assertEquals(true, results[0].success);
          System.assertEquals(true, results[1].success);
      }

      @isTest
      static void testCleanJsonResponse() {
          DocumentTypification__c doc = [SELECT Id FROM DocumentTypification__c LIMIT 1];

          String testCase1 = '```json\n{"test": "value"}\n```';

          DocumentExtractionParser.Request request = new DocumentExtractionParser.Request();
          request.jsonResponse = testCase1;
          request.documentTypificationId = doc.Id;

          Test.startTest();
          List<DocumentExtractionParser.Result> results = DocumentExtractionParser.parseAndUpdate(
              new List<DocumentExtractionParser.Request>{ request }
          );
          Test.stopTest();

          System.assertEquals(true, results[0].success);
      }

      @isTest
      static void testFindOrCreateSentence_CreateNew() {
          Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

          Map<String, Object> sentenceData = new Map<String, Object>{
              'sentenceNumber' => '456/2025',
              'courtName' => 'Juzgado de lo Social Número 2 de Barcelona',
              'sentenceDecision' => 'Desestima',
              'ratioDecidendi' => 'No procede la solicitud',
              'provenFact' => 'Hechos no probados'
          };

          Test.startTest();
          Id sentenceId = ValMainDocumentTypificationController.findOrCreateSentence(sentenceData, val.Id);
          Test.stopTest();

          System.assertNotEquals(null, sentenceId);

          Sentence__c sentence = [
              SELECT SentenceNumber__c, Valoration__c, Court__c, SentenceDecision__c
              FROM Sentence__c
              WHERE Id = :sentenceId
          ];

          System.assertEquals('456/2025', sentence.SentenceNumber__c);
          System.assertEquals(val.Id, sentence.Valoration__c);
          System.assertEquals('Desestima', sentence.SentenceDecision__c);
      }

      @isTest
      static void testFindOrCreateSentence_FindExisting() {
          Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

          // Crear sentencia primero
          Sentence__c existingSentence = new Sentence__c(
              Name = '789/2025',
              SentenceNumber__c = '789/2025',
              Valoration__c = val.Id
          );
          insert existingSentence;

          Map<String, Object> sentenceData = new Map<String, Object>{
              'sentenceNumber' => '789/2025',
              'sentenceDecision' => 'Estima Parcialmente'
          };

          Test.startTest();
          Id sentenceId = ValMainDocumentTypificationController.findOrCreateSentence(sentenceData, val.Id);
          Test.stopTest();

          System.assertEquals(existingSentence.Id, sentenceId);

          // Verificar que actualizó el campo
          Sentence__c sentence = [
              SELECT SentenceDecision__c
              FROM Sentence__c
              WHERE Id = :sentenceId
          ];

          System.assertEquals('Estima Parcialmente', sentence.SentenceDecision__c);
      }

      @isTest
      static void testGetSentences_FilteredByValoration() {
          Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

          // Crear sentencias para esta valoración
          Sentence__c sent1 = new Sentence__c(
              Name = '100/2025',
              SentenceNumber__c = '100/2025',
              Valoration__c = val.Id
          );
          Sentence__c sent2 = new Sentence__c(
              Name = '200/2025',
              SentenceNumber__c = '200/2025',
              Valoration__c = val.Id
          );
          insert new List<Sentence__c>{ sent1, sent2 };

          Test.startTest();
          List<Map<String, String>> sentences = ValMainDocumentTypificationController.getSentences(val.Id);
          Test.stopTest();

          System.assertEquals(2, sentences.size());
      }

      @isTest
      static void testGetSentenceById() {
          Valoracion__c val = [SELECT Id FROM Valoracion__c LIMIT 1];

          // Crear tribunal
          Id juzgadosRecordTypeId = Schema.SObjectType.Address__c
              .getRecordTypeInfosByName()
              .get('Juzgados')
              .getRecordTypeId();

          Address__c court = new Address__c(
              Name = 'Juzgado Test',
              RecordTypeId = juzgadosRecordTypeId
          );
          insert court;

          // Crear sentencia
          Sentence__c sent = new Sentence__c(
              Name = '300/2025',
              SentenceNumber__c = '300/2025',
              Valoration__c = val.Id,
              Court__c = court.Id,
              SentenceDecision__c = 'Estima'
          );
          insert sent;

          Test.startTest();
          Sentence__c result = ValMainDocumentTypificationController.getSentenceById(sent.Id);
          Test.stopTest();

          System.assertNotEquals(null, result);
          System.assertEquals('300/2025', result.SentenceNumber__c);
          System.assertEquals('Juzgado Test', result.Court__r.Name);
      }
  }