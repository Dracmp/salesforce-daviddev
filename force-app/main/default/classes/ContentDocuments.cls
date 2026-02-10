public class ContentDocuments {

    public class AssessmentNotes implements TriggerAction.AfterUpdate, TriggerAction.AfterInsert {
        public void afterInsert(List<ContentDocument> newList) {
            ContentDocumentService.linkAssessmentNoteToAccount(newList);
        }

        public void afterUpdate(List<ContentDocument> newList, List<ContentDocument> oldList) {
            ContentDocumentService.linkAssessmentNoteToAccount(newList);
        }
    }
}