public virtual class RemoteActionResponse {

    // Map to Lightning Design System css classes
    public static final String SUCCESS = 'success';
    public static final String WARNING = 'warning';
    public static final String ERROR = 'error';

    public String status;
    public String message;

    public RemoteActionResponse(String status, String message) {
        this.status = status;
        this.message = message;
    }
}