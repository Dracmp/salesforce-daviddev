public class ContentDocumentLinkHandler {

    public class AllUsersVisibility implements TriggerAction.BeforeInsert {
        public void beforeInsert(List<ContentDocumentLink> newList) {
            ContentDocumentLinkService.setAllUsersVisibility(newList);
        }
    }
}