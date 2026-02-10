@isTest
public class ValidatedIdNotificationWrapperTest {

	@isTest
	static void testParse() {
		String json = '{"FileName":"DocFileName.pdf","DocGUI":" e95dd99d-6401-4418-8843-57b1873cad40","DocStatus":"Signed","Downloaded":true,"Signers":[{"SignerGUI":"SignerGUI","SignerName":"NameOfSigner","SignatureStatus":"Signed","RejectionReason":null,"TypeOfID":"NIF","NumberID":"IdOfTheUser","OperationTime":"yyyy-MM-dd HH:mm:ss","UserNoticesInfo":[{"UserNoticeName":"UserNoticeDemo","UserNoticeObject":{"Choice":"I accept the content of the document"},"UserNoticeType":"RadioButtonSingleChoice"}]}]}';
		ValidatedIdNotificationWrapper obj = ValidatedIdNotificationWrapper.parse(json);
		System.assert(obj != null);
	}
}