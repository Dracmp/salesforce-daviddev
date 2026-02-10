public with sharing class ExternalDocumentRepository {

	private static final String CLOUD = 'Cloud';
    private static final String QUIP = 'Quip'; 

	public ExternalDocumentRepository() {
	}

	public static List<ExternalDocument__c> getDocumentById(Id documentId) {
		List<ExternalDocument__c> documents = new List<ExternalDocument__c>();
		if (String.isBlank(documentId)) {
			return documents;
		}
		try {
			List<ExternalDocument__c> query = [
	            SELECT Id, DocumentName__c, Checkbox__c, CreatedById,
                    CreatedBy.Name, CreatedDate     
	            FROM ExternalDocument__c 
	            WHERE Id =: documentId 
	            AND Service__c =: CLOUD
	            LIMIT 1
	        ];
	        documents.addAll(query);
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
		return documents;
	}

	public static List<ExternalDocument__c> getQuipDocumentById(String documentId) {
		List<ExternalDocument__c> documents = new List<ExternalDocument__c>();
		if (String.isBlank(documentId)) {
			return documents;
		}
		try {
			List<ExternalDocument__c> query = [
	            SELECT Id, DocumentName__c, CreatedById,
                    CreatedBy.Name, CreatedDate    
	            FROM ExternalDocument__c 
	            WHERE DocumentName__c =: documentId 
	            AND Service__c =: QUIP
	            LIMIT 1
	        ];
	        documents.addAll(query);
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
		return documents;
	}


	public static List<ExternalDocument__c> getOpportunityDocumentById(Id parentId, String service) {
		List<ExternalDocument__c> documents = new List<ExternalDocument__c>();
		if (String.isBlank(parentId)) {
			return documents;
		}
		try {
			List<ExternalDocument__c> query = [
	            SELECT Name, DisplayName__c, DocumentName__c, URL__c , Opportunity__c, 
                    FileSize__c, ContentType__c, Created__c, Service__c, Checkbox__c, CreatedById,
                    CreatedBy.Name, CreatedDate    
                FROM ExternalDocument__c 
                WHERE Opportunity__c =: parentId
                AND Service__c =: service
                ORDER BY Name DESC
	        ];
	        documents.addAll(query);
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
		System.debug(documents);
		return documents;
	}

	public static List<ExternalDocument__c> getCaseRecordDocumentById(Id parentId, String service) {
		List<ExternalDocument__c> documents = new List<ExternalDocument__c>();
		if (String.isBlank(parentId)) {
			return documents;
		}
		try {
			List<ExternalDocument__c> query = [
	            SELECT Name, DisplayName__c, DocumentName__c, URL__c , CaseRecord__c, 
                    FileSize__c, ContentType__c, Created__c, Service__c, Checkbox__c, CreatedById,
                    CreatedBy.Name, CreatedDate    
                FROM ExternalDocument__c 
                WHERE CaseRecord__c =: parentId
                AND Service__c =: service
                ORDER BY CreatedDate DESC
	        ];
	        documents.addAll(query);
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
		return documents;
	}

	public static List<ExternalDocument__c> getVisitDocumentById(Id parentId, String service) {
		List<ExternalDocument__c> documents = new List<ExternalDocument__c>();
		if (String.isBlank(parentId)) {
			return documents;
		}
		try {
			List<ExternalDocument__c> query = [
	            SELECT Name, DisplayName__c, DocumentName__c, URL__c , CaseRecord__c, 
                    FileSize__c, ContentType__c, Created__c, Service__c, Checkbox__c, CreatedById,
                    CreatedBy.Name, CreatedDate    
                FROM ExternalDocument__c 
                WHERE Visita__c =: parentId 
                AND Service__c =: service
                ORDER BY Name DESC
	        ];
	        documents.addAll(query);
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
		return documents;
	}

	public static List<ExternalDocument__c> getConsultDocumentById(Id parentId, String service) {
		List<ExternalDocument__c> documents = new List<ExternalDocument__c>();
		if (String.isBlank(parentId)) {
			return documents;
		}
		try {
			List<ExternalDocument__c> query = [
				SELECT Name, DisplayName__c, DocumentName__c, URL__c , CaseRecord__c, 
                    FileSize__c, ContentType__c, Created__c, Service__c, Checkbox__c, CreatedById,
                    CreatedBy.Name, CreatedDate    
                FROM ExternalDocument__c 
                WHERE Consulta__c =: parentId
                AND Service__c =: service
                ORDER BY Name DESC
	        ];
	        documents.addAll(query);
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
		return documents;
	}

	public static List<ExternalDocument__c> getAccountDocumentById(Id parentId, String service) {
		List<ExternalDocument__c> documents = new List<ExternalDocument__c>();
		if (String.isBlank(parentId)) {
			return documents;
		}
		try {
			List<ExternalDocument__c> query = [
                SELECT Name, DisplayName__c, DocumentName__c, URL__c , CaseRecord__c, 
                    FileSize__c, ContentType__c, Created__c, Service__c, Checkbox__c, CreatedById,
                    CreatedBy.Name, CreatedDate  
                FROM ExternalDocument__c 
                WHERE Account__c =: parentId
                AND Service__c =: service
                ORDER BY Name DESC
	        ];
	        documents.addAll(query);
		} catch(Exception e) {
			System.debug(e.getMessage());
		}
		return documents;
	}

}