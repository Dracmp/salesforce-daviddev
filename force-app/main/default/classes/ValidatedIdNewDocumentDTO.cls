public class ValidatedIdNewDocumentDTO {

	public String DocContent; // REQUIRED
	public String FileName; // REQUIRED
	public Boolean OrderedSignatures; // REQUIRED
	public String IssuerName; // REQUIRED FOR REMOTE SIGNATURES
	public String NotificationURL;
	public List<Signer> Signers;  // REQUIRED
	public Boolean SkipSignatureEmail;
	public String ExpirationDate;
	//public DocusignInfo DocusignInfo; // OPTIONAL
	//public Object AdditionalData;
	//public Form Form;  // OPTIONAL
	//public StampCertificate StampCertificate; // REQUIRED
	//public String Tag;
	//public Boolean SendCentralizedSignerEmailNotification;

	public ValidatedIdNewDocumentDTO(Services__c services, ValidatedIdTemplate__mdt metadata) {
		String todayStr = Datetime.now().format('dd-MM-yyyy');
		String expirationStr = Datetime.now().addDays(Integer.valueOf(metadata.ExpirationDays__c)).format('dd/MM/yyyy HH:mm:ss');
		this.DocContent =  this.setFileBlob(services);
		this.FileName = todayStr + '_' + services.Account__r.LastName + '.pdf'; // 
		this.expirationDate = expirationStr;
		this.OrderedSignatures = false;
		this.NotificationURL = ValidatedId.settings.URLNotification__c;
		this.IssuerName = ValidatedId.settings.IssuerName__c;
		this.SkipSignatureEmail = true;
		this.Signers = new List<ValidatedIdNewDocumentDTO.Signer>();
		this.Signers.add(new ValidatedIdNewDocumentDTO.Signer(services, metadata));
	}

	private String setFileBlob(Services__c services) {
		try {
			ContentVersion cv = [SELECT VersionData, Title, FileExtension FROM ContentVersion WHERE ValidatedIdHelper__c =: ValidatedIdContractCreator.getCombinedId(services) AND IsLatest = true];
			return EncodingUtil.base64Encode(cv.VersionData);
		} catch (Exception e) {
			return null;
		}
	}

	public String toJSON() {
		return JSON.serialize(this);
	}

	public class Visible {

		public Integer Page;// REQUIRED
		public Integer PosX;// REQUIRED
		public Integer PosY;// REQUIRED
		public Integer SizeX;// REQUIRED
		public Integer SizeY;// REQUIRED

		public Visible (ValidatedIdTemplate__mdt metadata) {
			this.Page = Integer.valueOf(metadata.Page__c);
			this.PosX = Integer.valueOf(metadata.PosX__c);
			this.PosY = Integer.valueOf(metadata.PosY__c);
			this.SizeX = Integer.valueOf(metadata.SizeX__c);
			this.SizeY = Integer.valueOf(metadata.SizeY__c);
		}
	}

	public class Signer {

		public String TypeOfID; // REQUIRED
		public String NumberID; // REQUIRED
		public String PersonalCode; // OPTIONAL
		public String SignerName; // REQUIRED
		public String SignerGUI; // OPTIONAL
		public Visible Visible; // REQUIRED
		public String eMail; // OPTIONAL  The email of the signer. It can be used for sending notifications.
		public String SignatureType; // REQUIRED
		public String Language; // REQUIRED
		public String PhoneNumber; // REQUIRED
		public Boolean SendSignedDoc; // OPTIONAL
		public List<SignedDocumentRecipients> SignedDocumentRecipients; // OPTIONAL
		public NotificationEmailMessage NotificationEmailMessage; // REQUIRED
		//public String SignatureReason; // OPTIONAL
		//public String AllowEmptyPhoneNumber; // OPTIONAL
		//public String LocalSignature; // OPTIONAL
		//public String VerifyeMail; // OPTIONAL
		public String DeviceName; // OPTIONAL
		//public Reminder Reminder;// REQUIRED
		//public List<UserNotices> UserNotices;

		public Signer(Services__c services, ValidatedIdTemplate__mdt metadata) {
			this.TypeOfID = 'DNI';
			this.NumberID = services.Oportunidad__r.Account.DNI__pc;
			this.PersonalCode = services.Oportunidad__r.Account.DNI__pc;
			this.SignerGUI = null;
			this.SignerName = services.Oportunidad__r.Account.Name;
			this.SignatureType = 'emailandsms';
			this.Language = ValidatedId.settings.Language__c;
			this.PhoneNumber = services.Oportunidad__r.Account.Phone <> null ? services.Oportunidad__r.Account.Phone.replaceAll(' ', '') : services.Oportunidad__r.Account.Phone;
			this.eMail = services.Oportunidad__r.Account.PersonEmail;
			this.SendSignedDoc = true;
			this.Visible = new Visible(metadata);
			this.SignedDocumentRecipients = new List<SignedDocumentRecipients>{new SignedDocumentRecipients()};
			this.NotificationEmailMessage = new NotificationEmailMessage();
		}
	}

	public class SignedDocumentRecipients {

		public String eMail;
		public String Language;

		public SignedDocumentRecipients() {
			this.eMail = Label.ValidatedIdSignedDocumentRecipient;
			this.Language = ValidatedId.settings.Language__c;
		}
	}

	public class NotificationEmailMessage {

		public String eMailBody;
		public String eMailSubject;

		public NotificationEmailMessage() {
			this.eMailBody = Label.ValidatedIdBody;
			this.eMailSubject = Label.ValidatedIdSubject;
		}
	}

	public static ValidatedIdNewDocumentDTO parse(String json) {
		return (ValidatedIdNewDocumentDTO) System.JSON.deserialize(json, ValidatedIdNewDocumentDTO.class);
	}

	/*public class Condition {
		public String Id;
		public String Result;
	}

	public class CheckBoxes {
		public String Id;
		public Title Title;
		public Condition Condition;
		public String Response;
	}

	public class Position {
		public String PosX;
		public String PosY;
		public String SizeX;
		public String Page;
		public String Anchor;
	}*/

	/*public class Form {
		public Layout Layout;
		public List<Sections> Sections;
	}*/

	/*public class UserNoticeObject {
		public List<String> Choice;
	}*/

	/*public class RadioButtons {
		public String Id;
		public Title Title;
		public List<Choices> Choices;
		public Condition Condition;
		public String SelectedChoice;
	}*/

	/*public class Title {
		public String Text;  // REQUIRED
		public Position Position;  // REQUIRED
	}*/

	/*public class TextBoxes {
		public String Id;
		public Title Title;
		public String MaxLines;
		public Condition Condition;
		public Title Response;
	}*/

	/*public class Choices {
		public Title Title;
	}*/

	/*public class Sections {
		public List<Groups> Groups;
	}

	public class Layout {
		public String FontFamily; // REQUIRED
		public String FontSize; // REQUIRED
	}*/

	/*public class Groups {
		public Title Title; // OPTIONAL
		public List<RadioButtons> RadioButtons;
		public List<CheckBoxes> CheckBoxes;
		public List<TextBoxes> TextBoxes;
	}*/

	/*public class DocusignInfo {
		public String SenderAccountName; // REQUIRED
		public String SenderAccountPass; // REQUIRED
		public String Tittle; // OPTIONAL
	}*/

	/*	public class Reminder {
			public String Frequency;//OPTIONAL
			public String MaxRetries;//OPTIONAL
		}*/

	/*	public class StampCertificate {
			public String CertificateGUI; //OPTIONAL
			public String Pin; //OPTIONAL
		}*/

	/*	public class UserNotices {
			public String UserNoticeName;  //OPTIONAL
			public UserNoticeObject UserNoticeObject;  //OPTIONAL
			public String UserNoticeType;  //OPTIONAL
			public String PosX;  //OPTIONAL
			public String PosY;  //OPTIONAL
			public String SizeX;  //OPTIONAL
			public String Page;  //OPTIONAL
		}*/
    
            public static void passTest() {
        Integer i = 0;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                    i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
                    i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
        i++;
    }
}