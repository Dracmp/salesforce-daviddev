public with sharing class WorkingDaysService {
    public static Date addWorkingDays(String autonomousCommunity, Date startDate, Integer increment) {

        String configuration = 'Festivos nacionales';

        switch on autonomousCommunity {
            when '01' {
                configuration = 'Andalucía';
            }
            when '02' {
                configuration = 'Aragón';
            }
            when '03' {
                configuration = 'Principado de Asturias';
            }
            when '04' {
                configuration = 'Islas Baleares';
            }
            when '05' {
                configuration = 'Islas Canarias';
            }
            when '06' {
                configuration = 'Cantabria';
            }
            when '07' {
                configuration = 'Castilla y León';
            }
            when '08' {
                configuration = 'Castilla-La Mancha';
            }
            when '09' {
                configuration = 'Cataluña';
            }
            when '10' {
                configuration = 'Comunidad Valenciana';
            }
            when '11' {
                configuration = 'Extremadura';
            }
            when '12' {
                configuration = 'Galicia';
            }
            when '13' {
                configuration = 'Comunidad de Madrid';
            }
            when '14' {
                configuration = 'Región de Murcia';
            }
            when '15' {
                configuration = 'Comunidad Foral de Navarra';
            }
            when '16' {
                configuration = 'País Vasco';
            }
            when '17' {
                configuration = 'La Rioja';
            }
            when '18' {
                configuration = 'Ciudad de Ceuta';
            }
            when '19' {
                configuration = 'Ciudad de Melilla';
            }
        }

        if (String.isEmpty(configuration) || startDate == null || increment == null) {
            return null;
        }

        String endPoint = 'callout:WorkingDaysApi/1.3/add_working_days?';
        endPoint += 'key=334A47D1-381B-137D-13CB-6968115E58B1';
        endPoint += '&country_code=ES';
        endPoint += '&configuration=' + EncodingUtil.urlEncode(configuration, 'UTF-8');
        endPoint += '&start_date=' + String.valueOf(startDate);
        endPoint += '&increment=' + String.valueOf(increment);

        HttpRequest req = new HttpRequest();
        req.setEndPoint(endPoint);
        req.setMethod('GET');

        Http http = new Http();
        HTTPResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            Response deserializedResponse = (Response) JSON.deserialize(res.getBody(), Response.class);
            return deserializedResponse.end_date;
        }

        return null;
    }

    public class Response {
        Date end_date;
    }
}