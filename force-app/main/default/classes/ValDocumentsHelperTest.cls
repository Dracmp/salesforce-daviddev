@isTest
  public class ValDocumentsHelperTest {

      @testSetup
      static void setup() {
          // Crear cuenta
          Account acc = new Account(FirstName = 'Max', LastName = 'Verstappen', DNI__pc = '33378183P');
          insert acc;

          // Crear oportunidad
          Opportunity opp = new Opportunity(
              Name = 'Test Opportunity',
              AccountId = acc.Id,
              StageName = 'Prospecting',
              CloseDate = Date.today()
          );
          insert opp;

          // Crear enfermedad base
          Disease__c disease = new Disease__c(Name = 'Artrosis');
          insert disease;
      }

      private static Valoracion__c createValoracion(String buyerPersona, String regimenSS, String laboralSituation) {
          Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

          Valoracion__c val = new Valoracion__c(
              Opportunity__c = opp.Id,
              BuyerPersona__c = buyerPersona,
              HasDependency__c = false,
              HasDisability__c = false,
              HasLifeInsurance__c = false,
              HasActiveContract__c = false,
              AccidentDate__c = null
          );

          // Solo asignar si no es null
          if (String.isNotBlank(regimenSS)) {
              val.Regimen_SS__c = regimenSS;
          }
          if (String.isNotBlank(laboralSituation)) {
              val.LaboralSituation__c = laboralSituation;
          }

          insert val;
          return val;
      }

      private static DiseaseDetail__c createDiseaseDetail(Id valoracionId, String name) {
          Disease__c disease = [SELECT Id FROM Disease__c LIMIT 1];

          DiseaseDetail__c dd = new DiseaseDetail__c(
              Name = name,
              Valoracion__c = valoracionId,
              Disease__c = disease.Id
          );
          insert dd;
          return dd;
      }

      private static DocumentTypification__c createDocument(Id valoracionId, String type, String status, Id diseaseDetailId) {
          Account acc = [SELECT Id FROM Account LIMIT 1];

          DocumentTypification__c doc = new DocumentTypification__c(
              Type__c = type,
              Status__c = status,
              Account__c = acc.Id,
              Valoracion__c = valoracionId,
              DiseaseDetail__c = diseaseDetailId,
              Category__c = 'juridico'
          );
          insert doc;
          return doc;
      }

      @isTest
      static void testGetDocumentsForValoracion_Persona1_Basic() {
          Valoracion__c val = createValoracion('persona_1', 'Régimen General', null);

          Test.startTest();
          List<ValAttachmentFile> docs = ValDocumentsHelper.getDocumentsForValoracion(val.Id);
          Test.stopTest();

          System.assertNotEquals(0, docs.size(), 'Debe haber documentos generados');

          Boolean hasDNI = false;
          for (ValAttachmentFile doc : docs) {
              if (doc.name == 'DNI') hasDNI = true;
          }
          System.assert(hasDNI, 'Debe incluir DNI para persona_1');
      }

      @isTest
      static void testGetDocumentsForValoracion_Persona3_WithINSS() {
          Valoracion__c val = createValoracion('persona_3', 'Régimen General', null);

          Test.startTest();
          List<ValAttachmentFile> docs = ValDocumentsHelper.getDocumentsForValoracion(val.Id);
          Test.stopTest();

          Boolean hasINSS = false;
          for (ValAttachmentFile doc : docs) {
              if (doc.name == 'Resolución INSS') hasINSS = true;
          }
          System.assert(hasINSS, 'Debe incluir Resolución INSS para persona_3');
      }

      @isTest
      static void testGetDocumentsForValoracion_Persona5_WithContractDocs() {
          Valoracion__c val = createValoracion('persona_5', null, null);

          Test.startTest();
          List<ValAttachmentFile> docs = ValDocumentsHelper.getDocumentsForValoracion(val.Id);
          Test.stopTest();

          Boolean hasContrato = false;
          Boolean hasNomina = false;
          Boolean hasFiniquito = false;

          for (ValAttachmentFile doc : docs) {
              if (doc.name == 'Contrato de trabajo') hasContrato = true;
              if (doc.name == 'Nómina') hasNomina = true;
              if (doc.name == 'Finiquito') hasFiniquito = true;
          }

          System.assert(hasContrato, 'Debe incluir Contrato para persona_5');
          System.assert(hasNomina, 'Debe incluir Nómina para persona_5');
          System.assert(hasFiniquito, 'Debe incluir Finiquito para persona_5');
      }

      @isTest
      static void testGetDocumentsForValoracion_WithRETA() {
          Valoracion__c val = createValoracion('persona_1', 'RETA', null);

          Test.startTest();
          List<ValAttachmentFile> docs = ValDocumentsHelper.getDocumentsForValoracion(val.Id);
          Test.stopTest();

          Boolean hasIAE = false;
          Boolean hasVidaLaboral = false;
          Boolean hasBases = false;

          for (ValAttachmentFile doc : docs) {
              if (doc.name == 'Certificado IAE') hasIAE = true;
              if (doc.name == 'Vida Laboral') hasVidaLaboral = true;
              if (doc.name == 'Bases de Cotización') hasBases = true;
          }

          System.assert(hasIAE, 'Debe incluir IAE para RETA');
          System.assert(hasVidaLaboral, 'Debe incluir Vida Laboral para RETA');
          System.assert(hasBases, 'Debe incluir Bases de Cotización para RETA');
      }

      @isTest
      static void testGetDocumentsForValoracion_WithOptionalFlags() {
          Valoracion__c val = createValoracion('persona_1', null, null);
          val.HasDependency__c = true;
          val.HasDisability__c = true;
          val.HasLifeInsurance__c = true;
          val.HasActiveContract__c = true;
          update val;

          Test.startTest();
          List<ValAttachmentFile> docs = ValDocumentsHelper.getDocumentsForValoracion(val.Id);
          Test.stopTest();

          Boolean hasDependencia = false;
          Boolean hasDiscapacidad = false;
          Boolean hasSeguroVida = false;
          Boolean hasContrato = false;

          for (ValAttachmentFile doc : docs) {
              if (doc.name == 'Resolución dependencia') hasDependencia = true;
              if (doc.name == 'Resolución discapacidad') hasDiscapacidad = true;
              if (doc.name == 'Seguro de vida') hasSeguroVida = true;
              if (doc.name == 'Contrato de trabajo') hasContrato = true;
          }

          System.assert(hasDependencia, 'Debe incluir Resolución dependencia');
          System.assert(hasDiscapacidad, 'Debe incluir Resolución discapacidad');
          System.assert(hasSeguroVida, 'Debe incluir Seguro de vida');
          System.assert(hasContrato, 'Debe incluir Contrato de trabajo');
      }

      @isTest
      static void testGetDocumentsForValoracion_WithAccidentDate() {
          Valoracion__c val = createValoracion('persona_1', 'Régimen General', null);
          val.AccidentDate__c = Date.today();
          update val;

          Test.startTest();
          List<ValAttachmentFile> docs = ValDocumentsHelper.getDocumentsForValoracion(val.Id);
          Test.stopTest();

          Boolean hasNomina = false;
          for (ValAttachmentFile doc : docs) {
              if (doc.name == 'Nómina') hasNomina = true;
          }

          System.assert(hasNomina, 'Debe incluir Nómina cuando hay fecha de accidente en RGSS');
      }

      @isTest
      static void testGetAllDiseaseDocuments_WithMultipleDiseases() {
          Valoracion__c val = createValoracion('persona_2', null, null);

          DiseaseDetail__c disease1 = createDiseaseDetail(val.Id, 'Artrosis mano');
          DiseaseDetail__c disease2 = createDiseaseDetail(val.Id, 'Depresión');

          createDocument(val.Id, 'Informe médico', 'Validado', disease1.Id);
          createDocument(val.Id, 'Informe médico', 'Pendiente de validar', disease2.Id);

          Map<Id, String> docMap = new Map<Id, String>();

          Test.startTest();
          List<ValAttachmentFile> docs = ValDocumentsHelper.getAllDiseaseDocuments(val.Id, 'persona_2', docMap);
          Test.stopTest();

          System.assertEquals(2, docs.size(), 'Debe haber 2 documentos de enfermedades');

          Boolean hasArtrosis = false;
          Boolean hasDepresion = false;

          for (ValAttachmentFile doc : docs) {
              if (doc.name == 'Artrosis mano') hasArtrosis = true;
              if (doc.name == 'Depresión') hasDepresion = true;
          }

          System.assert(hasArtrosis, 'Debe incluir Artrosis mano');
          System.assert(hasDepresion, 'Debe incluir Depresión');
      }

      @isTest
      static void testGetAllDiseaseDocuments_WithoutDocuments() {
          Valoracion__c val = createValoracion('persona_2', null, null);

          DiseaseDetail__c disease1 = createDiseaseDetail(val.Id, 'Diabetes');

          Map<Id, String> docMap = new Map<Id, String>();

          Test.startTest();
          List<ValAttachmentFile> docs = ValDocumentsHelper.getAllDiseaseDocuments(val.Id, 'persona_2', docMap);
          Test.stopTest();

          System.assertEquals(1, docs.size(), 'Debe haber 1 documento de enfermedad sin subir');
          System.assert(docs[0].fileNew, 'Debe estar marcado como nuevo');
      }

      @isTest
      static void testGetDocumentsWithContentDocument() {
          Valoracion__c val = createValoracion('persona_1', null, null);
          DocumentTypification__c doc = createDocument(val.Id, 'DNI', 'Validado', null);

          // Crear ContentVersion y ContentDocument
          ContentVersion cv = new ContentVersion(
              Title = 'DNI_Test',
              PathOnClient = 'DNI_Test.pdf',
              VersionData = Blob.valueOf('Test Content'),
              IsMajorVersion = true
          );
          insert cv;

          ContentVersion cvInserted = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];

          ContentDocumentLink cdl = new ContentDocumentLink(
              ContentDocumentId = cvInserted.ContentDocumentId,
              LinkedEntityId = doc.Id,
              ShareType = 'V'
          );
          insert cdl;

          Test.startTest();
          List<ValAttachmentFile> result = ValDocumentsHelper.getDocumentsForValoracion(val.Id);
          Test.stopTest();

          Boolean foundDocument = false;
          for (ValAttachmentFile file : result) {
              if (file.name == 'DNI' && file.contentDocumentId != null) {
                  foundDocument = true;
                  System.assertNotEquals(null, file.fileAttachmentName, 'Debe tener nombre de archivo');
              }
          }

          System.assert(foundDocument, 'Debe encontrar el documento con archivo adjunto');
      }

      @isTest
      static void testDocumentStates_ValidatedAndPending() {
          Valoracion__c val = createValoracion('persona_1', null, null);

          createDocument(val.Id, 'DNI', 'Validado', null);

          DiseaseDetail__c disease = createDiseaseDetail(val.Id, 'Test Disease');
          createDocument(val.Id, 'Informe médico', 'Pendiente de validar', disease.Id);

          Test.startTest();
          List<ValAttachmentFile> docs = ValDocumentsHelper.getDocumentsForValoracion(val.Id);
          Test.stopTest();

          Boolean hasValidated = false;
          Boolean hasPending = false;

          for (ValAttachmentFile doc : docs) {
              if (doc.fileValidated) hasValidated = true;
              if (doc.fileInValidation) hasPending = true;
          }

          System.assert(hasValidated, 'Debe haber documentos validados');
          System.assert(hasPending, 'Debe haber documentos pendientes');
      }

      @isTest
      static void testGetCategoryForDocument_AllPersonas() {
          Test.startTest();

          // Persona 3
          System.assertEquals('juridico', ValDocumentsHelper.getCategoryForDocument('persona_3', 'Resolución INSS'));

          // Persona 5
          System.assertEquals('juridico', ValDocumentsHelper.getCategoryForDocument('persona_5', 'Nómina'));
          System.assertEquals('otros', ValDocumentsHelper.getCategoryForDocument('persona_5', 'Finiquito'));

          // Persona 6
          System.assertEquals('juridico', ValDocumentsHelper.getCategoryForDocument('persona_6', 'Condiciones Particulares'));
          System.assertEquals('otros', ValDocumentsHelper.getCategoryForDocument('persona_6', 'Sentencia'));

          // Default
          System.assertEquals('juridico', ValDocumentsHelper.getCategoryForDocument('persona_1', 'DNI'));
          System.assertEquals('otros', ValDocumentsHelper.getCategoryForDocument('persona_x', 'Documento Random'));

          Test.stopTest();
      }

      @isTest
      static void testSetDocumentTexts_AllKnownTypes() {
          List<String> knownTypes = new List<String>{
              'DNI', 'Vida Laboral', 'Bases de Cotización', 'Parte de Baja', 'Informe médico'
          };

          Test.startTest();

          for (String docType : knownTypes) {
              ValAttachmentFile file = new ValAttachmentFile();
              file.name = docType;

              ValDocumentsHelper.setDocumentTexts(file, docType);

              System.assertNotEquals(null, file.title, 'Debe tener título para ' + docType);
              System.assertNotEquals(null, file.subtitle, 'Debe tener subtítulo para ' + docType);
              System.assertNotEquals(null, file.body, 'Debe tener body para ' + docType);
              System.assertNotEquals(null, file.titleError, 'Debe tener titleError para ' + docType);
          }

          Test.stopTest();
      }

      @isTest
      static void testSetDocumentTexts_GenericFallback() {
          ValAttachmentFile file = new ValAttachmentFile();
          file.name = 'Documento Desconocido';

          Test.startTest();
          ValDocumentsHelper.setDocumentTexts(file, 'Documento Desconocido');
          Test.stopTest();

          System.assertEquals('Documento Desconocido', file.title);
          System.assertEquals('DOCUMENTACIÓN ADICIONAL', file.subtitle);
      }

      @isTest
      static void testCategoryAssignment_FromDocumentTypification() {
          Valoracion__c val = createValoracion('persona_1', null, null);
          DocumentTypification__c doc = createDocument(val.Id, 'DNI', 'Validado', null);
          doc.Category__c = 'medico';
          update doc;

          Test.startTest();
          List<ValAttachmentFile> docs = ValDocumentsHelper.getDocumentsForValoracion(val.Id);
          Test.stopTest();

          for (ValAttachmentFile file : docs) {
              if (file.name == 'DNI') {
                  System.assertEquals('medico', file.category, 'Debe usar categoría del DocumentTypification');
              }
          }
      }
  }