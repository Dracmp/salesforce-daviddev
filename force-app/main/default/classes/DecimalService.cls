public without sharing class DecimalService {

    public static String format(Decimal d, Integer scale) {
        if (d == null || scale == null) {
            return '';
        }

        return d.setScale(scale).format();
    }
}