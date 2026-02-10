public without sharing class DateService {

    public static String format(Date d, String format) {
        if (d == null || String.isEmpty(format)) {
            return '';
        }

        return DateTime.newInstance(d.year(), d.month(), d.day()).format(format);
    }

    public static Integer monthsBetween(Date startDate, Date endDate) {
        if (startDate == null || endDate == null) {
            return null;
        }

        return startDate.monthsBetween(endDate);
    }
}