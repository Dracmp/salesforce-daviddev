public class GoogleStorageCallout extends HttpCallout {
	
	private String fileName;
	private String contentType;
	private Integer fileSize;
	private String fileBody;
	private Blob fileBlobBody;
	private GoogleCloudDocumentCreator.Upload uploadType;

	private Integer startByte;
	private Integer endByte;

	private String accessToken;
	public Boolean requiresAjaxCall;

	private static final String MEDIA = 'media';
	private static final String BASE_STORAGE = 'https://www.googleapis.com/storage/v1/b/';
	private static final String RESUMABLE = 'resumable';
	private static final String AUTHOIZATION = 'Authorization';
	private static final String BEARER = 'Bearer ';
	private static final String CONTENT_TYPE = 'Content-Type';
	private static final String CONTENT_LENGTH = 'Content-Length';
	private static final String RANGE = 'Content-Range';
	private static final String PREDEFINED_CONTENT_TYPE = 'application/json; charset=UTF-8';
	private static final String X_UPLOAD_CONTENT_TYPE = 'X-Upload-Content-Type';
	private static final String X_UPLOAD_CONTENT_LENGTH = 'X-Upload-Content-Length'; 

	public static GoogleStorage__c googleStorageSettings = GoogleStorage__c.getInstance();

	public GoogleStorageCallout() {
		super(Util.HTTP_GET, 'https://www.googleapis.com/storage/v1/b/campmanytest/o');
		setAccessToken();
		setHeaders();
	}

	public GoogleStorageCallout(String objectName) {
		super(Util.HTTP_DELETE, BASE_STORAGE + googleStorageSettings.BucketName__c + '/o/' + objectName);
		setAccessToken();
		setHeaders();
	}

	public GoogleStorageCallout(String fileName, String contentType, String fileBody, Integer fileSize, GoogleCloudDocumentCreator.Upload uploadType) {
		this(fileName, contentType, fileBody, null, fileSize, uploadType, null, null);
	}

	public GoogleStorageCallout(String contentType, String fileBody, String locationUrl, GoogleCloudDocumentCreator.Upload uploadType, Integer startByte, Integer endByte, Integer fileSize) {
		this(null, contentType, fileBody, locationUrl, fileSize, uploadType, startByte, endByte);
	}

	private GoogleStorageCallout(String fileName, String contentType, String fileBody,  String locationUrl, Integer fileSize,
			GoogleCloudDocumentCreator.Upload uploadType, Integer startByte, Integer endByte) {
		super(determineRequestType(uploadType), buildEndpoint(fileName, uploadType, locationUrl));
		this.fileName = fileName;
		this.contentType = contentType;
		this.fileBody = fileBody;
		this.fileSize = fileSize;
		this.uploadType = uploadType;
		this.startByte = startByte;
		this.endByte = endByte;

		setAccessToken();
		setRequestBody();
		setHeaders();
	}

	private static String determineRequestType(GoogleCloudDocumentCreator.Upload uploadType) {
		String requestType;
		if (uploadType == GoogleCloudDocumentCreator.Upload.SIMPLE || uploadType == GoogleCloudDocumentCreator.Upload.RESUMABLE_CREATION) {
			requestType = Util.HTTP_POST;
		} else if (uploadType == GoogleCloudDocumentCreator.Upload.RESUMABLE_UPLOAD) {
			requestType = Util.HTTP_PUT;
		}
		return requestType;
	}

	private static String buildEndpoint(String fileName, GoogleCloudDocumentCreator.Upload uploadType, String locationUrl) {
		String endpoint;
		if (uploadType == GoogleCloudDocumentCreator.Upload.SIMPLE) {
			endpoint = googleStorageSettings.URL__c + googleStorageSettings.BucketName__c + '/o?uploadType=' + MEDIA + '&name=' + fileName;
		} else if (uploadType == GoogleCloudDocumentCreator.Upload.RESUMABLE_CREATION) {
			endpoint = googleStorageSettings.URL__c + googleStorageSettings.BucketName__c + '/o?uploadType=' + RESUMABLE;
		} else {
			endpoint = locationUrl.replace('&amp;', '&');
		}
		return endpoint;
	}

	private void setRequestBody() {
		if (this.uploadType == GoogleCloudDocumentCreator.Upload.SIMPLE || this.uploadType == GoogleCloudDocumentCreator.Upload.RESUMABLE_UPLOAD) {
			this.request.setBodyAsBlob(EncodingUtil.base64Decode(this.fileBody));
		} else {
			this.request.setBody(this.fileBody);
		}
	}

	private void setHeaders() {
		this.request.setHeader(AUTHOIZATION, BEARER + this.accessToken);
		if (this.uploadType == GoogleCloudDocumentCreator.Upload.SIMPLE) {
			this.request.setHeader(CONTENT_TYPE, this.contentType);
			this.request.setHeader(CONTENT_LENGTH, String.valueOf(this.fileSize));
		} else if (this.uploadType == GoogleCloudDocumentCreator.Upload.RESUMABLE_CREATION) {
			this.request.setHeader(CONTENT_TYPE, PREDEFINED_CONTENT_TYPE);
			this.request.setHeader(CONTENT_LENGTH, String.valueOf(this.fileBody.length()));
			this.request.setHeader(X_UPLOAD_CONTENT_TYPE, this.contentType);
			this.request.setHeader(X_UPLOAD_CONTENT_LENGTH, String.valueOf(this.fileSize));
			System.debug('x_content tyep : ' + this.contentType);
			System.debug('x_content length : ' + String.valueOf(this.fileSize));
		} else if (this.uploadType == GoogleCloudDocumentCreator.Upload.RESUMABLE_UPLOAD) {
			this.request.setHeader(CONTENT_TYPE, this.contentType);
			this.request.setHeader(CONTENT_LENGTH, String.valueOf(calculateFileSize(this.startByte, this.endByte)));
			this.request.setHeader(RANGE, 'bytes ' + String.valueOf(this.startByte) + '-' + String.valueOf(this.endByte - 1)
				+ '/' + String.valueOf(this.fileSize));
			System.debug('content type : ' + this.request.getHeader(CONTENT_TYPE));
			System.debug('content length : ' + this.request.getHeader(CONTENT_LENGTH));
			System.debug('range : ' + this.request.getHeader(RANGE));
		}
	}

	private void setAccessToken() {
		GoogleAuthentication.AuthenticationResponse response = GoogleAuthentication.getAccessToken(GoogleAuthentication.WRITE_SCOPE);
		this.accessToken = response.accessToken;
		this.requiresAjaxCall = response.requiresAjaxCall;
	}

	public void refreshAccessToken() {
		GoogleAuthentication.AuthenticationResponse response = GoogleAuthentication.fetchNewAccessToken(GoogleAuthentication.WRITE_SCOPE);
		this.accessToken = response.accessToken;
		this.requiresAjaxCall = response.requiresAjaxCall;
	}

	public void setAuthorizationHeader(String accessToken) {
		this.request.setHeader(AUTHOIZATION, BEARER + accessToken);
	}

	private static Integer calculateFileSize(Integer startByte, Integer endByte) {
		return endByte - startByte;
	}

	private static String buildRange(Integer startByte, Integer endByte) {
		return 'bytes=' + String.valueOf(startByte) + '-' + String.valueOf(endByte);
	}
}