public without sharing class UserService {
    @AuraEnabled(cacheable=true)
    public static User getPremiumLawyer(Id userId) {
        if (String.isBlank(userId)) {
            return new User();
        }

        List<User> users = new List<User>([
            SELECT Id, FirstName, FullPhotoUrl
            FROM User
            WHERE Id = :userId
        ]);

        if (users.isEmpty()) {
            return new User();
        }

        return users[0];
    }
}