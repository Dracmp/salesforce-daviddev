public without sharing class GeoService {
    public static String getAutonomousCommunity(String province) {
        if (String.isEmpty(province)) {
            return null;
        }

        String autonomousCommunity = null;

        switch on province {
            when '04', '11', '14', '18', '21', '23', '29', '41' {
                autonomousCommunity = '01';
            }
            when '22', '44', '50' {
                autonomousCommunity = '02';
            }
            when '33' {
                autonomousCommunity = '03';
            }
            when '07' {
                autonomousCommunity = '04';
            }
            when '35', '38' {
                autonomousCommunity = '05';
            }
            when '39' {
                autonomousCommunity = '06';
            }
            when '05', '09', '24', '34', '37', '40', '42', '47', '49' {
                autonomousCommunity = '07';
            }
            when '02', '13', '16', '19', '45' {
                autonomousCommunity = '08';
            }
            when '08', '17', '25', '43' {
                autonomousCommunity = '09';
            }
            when '51' {
                autonomousCommunity = '18';
            }
            when '01', '48', '20' {
                autonomousCommunity = '16';
            }
            when '06', '10' {
                autonomousCommunity = '11';
            }
            when '15', '27', '32', '36' {
                autonomousCommunity = '12';
            }
            when '28' {
                autonomousCommunity = '13';
            }
            when '52' {
                autonomousCommunity = '19';
            }
            when '30' {
                autonomousCommunity = '14';
            }
            when '31' {
                autonomousCommunity = '15';
            }
            when '03', '12', '46' {
                autonomousCommunity = '10';
            }
            when '26' {
                autonomousCommunity = '17';
            }
            when else {
                autonomousCommunity = 'Festivos nacionales';
            }
        }

        return autonomousCommunity;
    }
}