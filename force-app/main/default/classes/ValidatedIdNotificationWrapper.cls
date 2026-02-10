public class ValidatedIdNotificationWrapper {

	public String FileName;	//DocFileName.pdf
	public String DocGUI;	// e95dd99d-6401-4418-8843-57b1873cad40
	public String DocStatus;	//Signed
	public boolean Downloaded;
	public List<cls_Signers> Signers;

	class cls_Signers {

		public String SignerGUI;	//SignerGUI
		public String SignerName;	//NameOfSigner
		public String SignatureStatus;	//Signed
		public cls_RejectionReason RejectionReason;
		public String TypeOfID;	//NIF
		public String NumberID;	//IdOfTheUser
		public String OperationTime;	//yyyy-MM-dd HH:mm:ss
		public List<cls_UserNoticesInfo> UserNoticesInfo;

	}

	class cls_RejectionReason {

	}

	class cls_UserNoticesInfo {

		public String UserNoticeName;	//UserNoticeDemo
		public cls_UserNoticeObject UserNoticeObject;
		public String UserNoticeType;	//RadioButtonSingleChoice

	}

	class cls_UserNoticeObject {

		public String Choice;	//I accept the content of the document

	}

	public static ValidatedIdNotificationWrapper parse(String json){
		return (ValidatedIdNotificationWrapper) System.JSON.deserialize(json, ValidatedIdNotificationWrapper.class);
	}
}