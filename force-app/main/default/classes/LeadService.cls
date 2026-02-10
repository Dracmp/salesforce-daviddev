public without sharing class LeadService {
    private static LeadSelector leadSelector = new LeadSelector();  

    public interface LeadServiceInterface {
        Lead getLead(Id leadId);
        Map<String, Object> findDuplicatesByEmail(String email);
        Map<String, Object> findDuplicatesByPhone(String phone);
        Map<String, Object> createLead(Lead createLead);
        Map<String, Object> updateLead(Lead updatedLead);
        void leadRoundRobin(List<Lead> leads);
        void setPhonePrefix(Lead fixLead);
    }

    public without sharing class LeadServiceImpl implements LeadServiceInterface {
        
        public Lead getLead(Id leadId) {   
            return leadSelector.selectByIdExternalUser(new Set<Id>{leadId}).get(0);           
        }

        public Map<String, Object> findDuplicatesByEmail(String email) {
            Map<String, Object> resultMap = new Map<String, Object>();
        
            List<Lead> lstLead = leadSelector.selectByEmail(email);
            Map<Id, Lead> leadMap = new Map<Id, Lead>(lstLead);
        
            resultMap.put('leads', leadMap);
            resultMap.put('found', !leadMap.isEmpty());
        
            return resultMap;
        }        
    
        public Map<String, Object> findDuplicatesByPhone(String phone) {            
            Map<String, Object> resultMap = new Map<String, Object>();  
    
            List<Lead> lstLead = leadSelector.selectByPhone(phone);
            Map<Id, Lead> leadMap = new Map<Id, Lead>(lstLead);
    
            resultMap.put('leads', leadMap);
            resultMap.put('found', !leadMap.isEmpty());

            return resultMap;
        }

        public Map<String, Object> createLead(Lead createLead){
            Map<String, Object> result = new Map<String, Object>();

            fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{Lead.SObjectType}
            );

            try {
                uow.registerNew(createLead);
                uow.commitWork();
                result.put('success', true);
                result.put('leadId', createLead.Id);
            } catch(Exception e) {
                result.put('success', false);
                result.put('error', e.getMessage());
            }
            return result; 
        }

        public Map<String, Object> updateLead(Lead updatedLead){
            Map<String, Object> result = new Map<String, Object>();
                    
            fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{Lead.SObjectType}
            ); 

            try {
                uow.registerDirty(updatedLead);
                uow.commitWork();
                result.put('success', true);
                result.put('leadId', updatedLead.Id);
            } catch(Exception e) {
                result.put('success', false);
                result.put('error', e.getMessage());
            }
            return result; 
        }
        
        public void LeadRoundRobin(List<Lead> leads) {
            UserSelector userSelector = new UserSelector();
            List<User> users = userSelector.selectByDivisionName('G');
            List<User> availableUsers = new List<User>();
            
            for (User user : users) {
                if (!user.Working_on_Lead__c) {
                    availableUsers.add(user);
                }
            }
            
            if (availableUsers.isEmpty()) {
                for (User user : users) {
                    user.Working_on_Lead__c = false;
                }
                update users;
                availableUsers.addAll(users);
            }
            
            List<User> usersToUpdate = new List<User>();
            List<Lead> leadsToUpdate = new List<Lead>();
            
            for (Lead lead : leads) {
                if (availableUsers.isEmpty()) break;
                Integer randomIndex = Math.mod(Math.abs(Crypto.getRandomInteger()), availableUsers.size());
                User selectedUser = availableUsers[randomIndex];
                
                lead.OwnerId = selectedUser.Id;
                selectedUser.Working_on_Lead__c = true; 
                
                availableUsers.remove(randomIndex);
                usersToUpdate.add(selectedUser);
                leadsToUpdate.add(lead);
            }
            
            if (!usersToUpdate.isEmpty()) {
                update usersToUpdate;
            }
            if (!leadsToUpdate.isEmpty()) {
                update leadsToUpdate;
            }
        }  
        
        public void setPhonePrefix(Lead fixLead) {
            if (String.isNotBlank(fixLead.Phone)) {
                if (Pattern.compile('^\\+\\s*34').matcher(fixLead.Phone).find()) {
                    fixLead.Phone = fixLead.Phone.normalizeSpace();
                } else {
                    fixLead.Phone = '+34' + fixLead.Phone.normalizeSpace();
                }
            }            
        }
    }
}