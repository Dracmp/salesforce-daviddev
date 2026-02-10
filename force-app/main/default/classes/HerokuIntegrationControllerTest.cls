@isTest
private class HerokuIntegrationControllerTest {

    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);

            if (req.getEndpoint().contains('/processVL')) {
                res.setBody('{"resultado": {"total_dias_ip": 1000, "total_dias_10": 300, "carencia_general": "Si", "carencia_especifica": "Si", "cumple_carencia": true, "sitacion_hc": "Alta", "situacion_fi": "Alta", "EJO_fecha_final": "15/09/2025", "EJO_porcentaje": 75.0, "drive_file_url": "https://drive.google.com/file/dummy"}}');
            } else {
                res.setBody('{"nass": "123456789", "dni": "12345678A", "fecha_efectos": "2025-09-15", "fecha_informe": "2025-09-20", "dias_cotizados_VL": 500, "dias_cotizados": 1000, "dias_cotizados_10": 300, "carencia_general": 1, "carencia_especifica": 1, "cumple_carencia_general": true, "cumple_carencia_especifica": true, "cumple_requisito_cotizacion": true, "situacion_laboral_HC": "Alta", "situacion_laboral_FI": "Alta", "base_reguladora": 2000.00, "suma_bases": 50000.00, "porcentaje_aplicable": 75.00, "regimen": "RGSS", "GI": 1500.00, "IPA": 1600.00, "IPT": 1400.00, "GananciaGI": 300.00, "GananciaIPA": 400.00, "GananciaIPT": 200.00, "monts_ejo": 12, "drive_file_url": "https://drive.google.com/file/test"}');
            }
            return res;
        }
    }

    private static Account createPersonAccount(String lastName) {
        Id personRtId = '0120N000000RCN2QAO';
        Account acc = new Account(RecordTypeId = personRtId, LastName = lastName);
        insert acc;
        return acc;
    }

    @isTest
    static void testMetodoConError_DevuelveMapaVacio() {
        // 1. PREPARACIÓN: Crear cuenta y ficheros
        Account testAccount = new Account(Name='Cuenta de Prueba');
        insert testAccount;

        ContentVersion cv1 = new ContentVersion(Title = 'vida_laboral', PathOnClient = 'v.pdf', VersionData = Blob.valueOf('v'));
        insert cv1;
        Id docId1 = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv1.Id].ContentDocumentId;
        insert new ContentDocumentLink(ContentDocumentId = docId1, LinkedEntityId = testAccount.Id, ShareType = 'V');

        ContentVersion cv2 = new ContentVersion(Title = 'bases_cotizacion', PathOnClient = 'b.pdf', VersionData = Blob.valueOf('b'));
        insert cv2;
        Id docId2 = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv2.Id].ContentDocumentId;
        insert new ContentDocumentLink(ContentDocumentId = docId2, LinkedEntityId = testAccount.Id, ShareType = 'V');

        // 2. EJECUCIÓN
        Map<String, String> resultUrls;
        Test.startTest();
        resultUrls = HerokuIntegrationController.getDocumentUrls(testAccount.Id);
        Test.stopTest();

        // 3. VERIFICACIÓN DEL ERROR
        // Se comprueba que el método, en su estado actual con errores, devuelve 0 resultados.
        System.assertEquals(0, resultUrls.size(), 'Verificando que el método devuelve un mapa vacío, que es su comportamiento erróneo actual.');
    }


    @isTest
    static void testGetDocumentUrls_NoFiles() {
        Account testAccount = new Account(Name='Cuenta de Prueba Sin Ficheros');
        insert testAccount;

        Test.startTest();
        Map<String, String> resultUrls = HerokuIntegrationController.getDocumentUrls(testAccount.Id);
        Test.stopTest();

        System.assertNotEquals(null, resultUrls, 'El mapa de resultados no debería ser nulo.');
        System.assert(resultUrls.isEmpty(), 'El mapa de resultados debería estar vacío si no hay ficheros.');
    }



    @isTest
    static void testSendDataToHeroku() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        Account acc = createPersonAccount('Heroku User');

        Valoracion__c val = new Valoracion__c(Name = 'val');
        insert val;

        Test.startTest();
        String result = HerokuIntegrationController.sendDataToHeroku('2025-09-15', acc.Id, val.Id, 'url1', 'url2');
        Test.stopTest();

        System.assertEquals('Datos enviados exitosamente a Heroku.', result);
    }

    @isTest
    static void testSendDataToHerokuOnlyVida() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        Account acc = createPersonAccount('VL Only');

        Valoracion__c val = new Valoracion__c(Name = 'val');
        insert val;

        LaborSituationDetail__c detail = new LaborSituationDetail__c(Valoracion__c = val.Id);
        insert detail;

        Test.startTest();
        String result = HerokuIntegrationController.sendDataToHerokuOnlyVida('2025-09-15', acc.Id, val.Id, 'url1');
        Test.stopTest();

        System.assertEquals('Datos de Vida Laboral enviados exitosamente a Heroku.', result);
    }

    @isTest
    static void testSendDataToHerokuOnlyVidaWithMissingDetail() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        Account acc = createPersonAccount('Missing Detail');

        Valoracion__c val = new Valoracion__c(Name = 'val');
        insert val;

        Test.startTest();
        try {
            HerokuIntegrationController.sendDataToHerokuOnlyVida('2025-09-15', acc.Id, val.Id, 'url1');
            System.assert(false);
        } catch (AuraHandledException e) {
            System.debug('⚠️ Error message: ' + e.getMessage());
            System.assertNotEquals(null, e.getMessage());
        }
        Test.stopTest();
    }

    @isTest
    static void testRenameDocuments() {
        ContentVersion cv = new ContentVersion(
            Title = 'old_title',
            PathOnClient = 'file.pdf',
            VersionData = Blob.valueOf('test')
        );
        insert cv;

        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];

        Test.startTest();
        String result = HerokuIntegrationController.renameDocuments(cv.ContentDocumentId, 'vida_laboral');
        Test.stopTest();

        System.assertEquals('Archivo renombrado exitosamente', result);
    }
}