public inherited sharing class Util {

	public static final String HTTP_GET = 'GET';
    public static final String HTTP_POST = 'POST';
    public static final String HTTP_PUT = 'PUT';
    public static final String HTTP_DELETE = 'DELETE';
    public static final String URL_PATH_SEPARATOR = '/';


    public static Boolean IsCurrentEnvironmentSandbox {
        get {
            if (IsCurrentEnvironmentSandbox == null) {
                IsCurrentEnvironmentSandbox = [SELECT IsSandbox FROM Organization LIMIT 1][0].IsSandbox;
            }
            return IsCurrentEnvironmentSandbox;
        }
        set;
    }
}