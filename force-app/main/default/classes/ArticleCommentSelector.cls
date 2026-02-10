public without sharing class ArticleCommentSelector extends fflib_SObjectSelector{
    
   public Schema.SObjectType getSObjectType(){
        return Article_Comment__c.sObjectType;
     }

     public List<Schema.SObjectField> getSObjectFieldList(){
         return new List<Schema.SObjectField> {
            Article_Comment__c.Id, 
            Article_Comment__c.Body__c,
            Article_Comment__c.Knowledge_Parent__c,  
            Article_Comment__c.Parent_Comment__c,
            Article_Comment__c.CreatedDate,
            Article_Comment__c.CreatedById
         };
      }

   public List<Article_Comment__c> selectById(Set<Id> recordIds){
        return (List<Article_Comment__c>) selectSObjectsById(recordIds);
     }

   public List<Article_Comment__c> selectByParentId(Id articleParentId){
        fflib_QueryFactory query = newQueryFactory();
        query.selectField('CreatedBy.Name');
        query.setCondition('Knowledge_Parent__c = :articleParentId');
        return (List<Article_Comment__c>) Database.query( query.toSOQL() );
   }

   public List<Article_Comment__c> selectChildComment(Id commentParentId){
        fflib_QueryFactory query = newQueryFactory();
        query.setCondition('Parent_Comment__c = :commentParentId');
        return (List<Article_Comment__c>) Database.query( query.toSOQL() );
   }
}