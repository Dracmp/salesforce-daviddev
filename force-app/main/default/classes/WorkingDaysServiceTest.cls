@IsTest
public class WorkingDaysServiceTest {

    @IsTest
    static void testAddWorkingDays_1() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '01';
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_2() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '02'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_3() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '03'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_4() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '04'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_5() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '05'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_6() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '06'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_7() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '07'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }


    @IsTest
    static void testAddWorkingDays_8() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '08'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_9() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '09'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_10() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '10'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_11() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '11'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_12() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '12'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_13() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '13'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    @IsTest
    static void testAddWorkingDays_14() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String autonomousCommunity = '14'; 
        Date startDate = Date.newInstance(2024, 11, 6);
        Integer increment = 5;

        Date result = WorkingDaysService.addWorkingDays(autonomousCommunity, startDate, increment);

        System.assertNotEquals(null, result, 'La fecha de fin no debe ser nula');
        System.assertEquals(Date.newInstance(2024, 11, 13), result, 'La fecha calculada no coincide con la esperada');
    }

    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            // Creación de la respuesta simulada
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            // Simulación del cuerpo de respuesta de la API
            res.setBody('{"end_date": "2024-11-13"}');
            return res;
        }
    }
}