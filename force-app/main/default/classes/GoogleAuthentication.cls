public with sharing class GoogleAuthentication {
	//todo install jks file into salesforce in certificates and key management

	private final static String PRIVATE_KEY = 'google_cloud';
    private final static String AUTH_ENDPOINT = 'https://www.googleapis.com/oauth2/v4/token';
    public final static String WRITE_SCOPE = 'https://www.googleapis.com/auth/cloud-platform';
    private final static String JWS_SCOPE = 'scope';
    private final static String JWS_IAT = 'iat';
    private final static String JWS_EXP = 'exp';

    private static GoogleStorage__c googleStorageSettings = GoogleStorage__c.getOrgDefaults();

    public static AuthenticationResponse getAccessToken(String scope) {
        if (Test.isRunningTest()) {
            AuthenticationResponse response = new AuthenticationResponse('Dummy Token');
            return response;
        }
        return fetchNewAccessToken(scope);
    }

    public static AuthenticationResponse fetchNewAccessToken(String scope) {
        Auth.JWT jwt = new Auth.JWT();
        String serviceAccountEmail = googleStorageSettings.ServiceAccountEmail__c;
        Map<String, Object> claimMap = buildClaimMap(scope);

        jwt.setIss(serviceAccountEmail);
        jwt.setAud(AUTH_ENDPOINT);
        jwt.setAdditionalClaims(claimMap);

        // 'privatekey' cert created using java keytool converting p12 file obtained from google to jks
        Auth.JWS jws = new Auth.JWS(jwt, PRIVATE_KEY);

        // may throw a Auth.JWTBearerTokenExchange.​JWTBearerTokenExchangeException​
        Auth.JWTBearerTokenExchange bearer = new Auth.JWTBearerTokenExchange(AUTH_ENDPOINT, jws);
        System.debug('HTTP Response: ' + bearer.getHttpResponse().getBody());
        AuthenticationResponse response = new AuthenticationResponse(bearer.getAccessToken());

        if (response.accessToken != null) {
            System.debug('Response Token:' +  response.accessToken);
            Integer indexOfDots = response.accessToken.indexOf('....');
            if (indexOfDots > 0) {
                response.accessToken = response.accessToken.substring(0, indexOfDots);
            }
            response.requiresAjaxCall = false;
        }

        return response;
    }

    private static Map<String, Object> buildClaimMap(String scope) {
        Map<String, Object> claimMap = new Map<String, Object>();
        String issueTime = getIssueTime();
        String expirationTime = getExpirationTime(issueTime);

        claimMap.put(JWS_SCOPE, scope);
        claimMap.put(JWS_IAT,   issueTime);
        claimMap.put(JWS_EXP,   expirationTime);

        return claimMap;
    }

    private static String getIssueTime() {
        Long timeSince = System.now().getTime();
        String iatTime = String.valueOf(timeSince);
        return iatTime;
    }

    private static String getExpirationTime(String issueTime) {
        Long longIssueTime = Long.valueOf(issueTime);
        String expTime = String.valueOf(longIssueTime - 3600); // Hour expiration time
        return expTime;
    }

    public class AuthenticationResponse {
        public String accessToken;
        public Boolean requiresAjaxCall;

        public AuthenticationResponse(String accessToken) {
            this.accessToken = accessToken;
            this.requiresAjaxCall = false;
        }
    }

}