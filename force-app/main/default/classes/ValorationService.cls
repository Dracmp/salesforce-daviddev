public with sharing class ValorationService {

    private static AccountSelector accountSelector = new AccountSelector();
    
    public interface ValorationServiceInterface {
        Map<String, Object> createValorationFromForm(Valoracion__c valoration);
        void valorationRoundRobin (List<Valoracion__c> valoraciones);
        void updateValoration(Valoracion__c val);
        Map<String, Object> getValorationUrl(Id valorationId);
    }
    
    public without sharing class ValorationServiceImpl implements ValorationServiceInterface {
        
        public Map<String, Object> createValorationFromForm(Valoracion__c valoration) {
            Map<String, Object> result = new Map<String, Object>();
            
            Savepoint sp = Database.setSavePoint();
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ Valoracion__c.sObjectType});
            
            try {
                uow.registerNew(valoration);
                uow.commitWork();
                result.put('success', true);
                result.put('valorationId', valoration.Id);
            } catch(Exception e) {
                Database.rollback(sp);
                result.put('success', false);
                result.put('error', e.getMessage());
            }
            return result;
        }

        public void updateValoration(Valoracion__c val){

             fflib_SObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{
                    Valoracion__c.SObjectType
                }
            );

            uow.registerDirty(val);
            uow.commitWork();
        }

        public Map<String, Object> getValorationUrl(Id valorationId) {
            Map<String, Object> result = new Map<String, Object>();
            try {                
                Valoracion__c val = [SELECT Id, Name, Account_Name__c, Stage__c, Type__c, Opportunity__c
                                    FROM Valoracion__c
                                    WHERE Id =:valorationId  
                                    LIMIT 1];

                String sandbox = getSandboxName();
                String environment;
                if (sandbox == 'int') {
                    environment = 'Int_Valoracion';
                } else if (sandbox == 'uat') {
                    environment = 'Uat_Valoracion';
                } else {
                    environment = 'Prod_Valoracion';
                }

                String status = val.Stage__c == 'DNI Introducido' ? '' : '_Iniciada';
                String metadataLabel = environment + status;                
                Custom_Site_URL__mdt metadata = [
                    SELECT URL__c 
                    FROM Custom_Site_URL__mdt 
                    WHERE DeveloperName = :metadataLabel 
                    LIMIT 1
                ];          
                      
                result.put('success', true);
                result.put('status', status);
                result.put('url', metadata.URL__c);                
            } catch (Exception e) {
                System.debug('Error fetching Custom Metadata: ' + e.getMessage());
                result.put('success', false);
                result.put('error', e.getMessage());
            }        
            return result;
        }
        
        public void valorationRoundRobin (List<Valoracion__c> valoraciones) {            
            
            Set<Id> oppIds = new Set<Id>();
            for (Valoracion__c valoration : valoraciones) {
                if(valoration.Source__c == 'Interno') continue;
                if (valoration.Opportunity__c != null) {
                    oppIds.add(valoration.Opportunity__c);
                }                
            }
           
            Map<Id, Opportunity> oppMap = new Map<Id, Opportunity>(
                [SELECT Id, AccountId FROM Opportunity WHERE Id IN :oppIds]
            );

            Set<Id> accountIds = new Set<Id>();
            for (Opportunity opp : oppMap.values()) {
                if (opp.AccountId != null) {
                    accountIds.add(opp.AccountId);
                }
            }

            Map<Id, Lead> leadByAccountId = new Map<Id, Lead>();
            for (Lead l : [SELECT Id, OwnerId, ConvertedAccountId, ConvertedDate 
                        FROM Lead 
                        WHERE IsConverted = TRUE 
                        AND ConvertedAccountId IN :accountIds]) {
                leadByAccountId.put(l.ConvertedAccountId, l);
            }

            Map<Id, Account> infoAccountByAccountId = new Map<Id, Account>();

            for (Account infoAccount : accountSelector.selectByIdGuestUser(accountIds)) {
                infoAccountByAccountId.put(infoAccount.Id, infoAccount);
            }
               
            List<Opportunity> opportunitiesToUpdate = new List<Opportunity>();  
            List<Account> accountsToUpdate = new List<Account>(); 

            for (Valoracion__c valoration : valoraciones) {

                Opportunity opp = oppMap.get(valoration.Opportunity__c);

                if (opp != null && opp.AccountId != null) {
                    Lead origenLead = leadByAccountId.get(opp.AccountId);
                    if (origenLead != null) {
                        valoration.OwnerId = origenLead.OwnerId;
                        opp.OwnerId = origenLead.OwnerId;
                        opportunitiesToUpdate.add(opp);

                        if (origenLead.ConvertedDate == Date.today()) {
                            Account acc = infoAccountByAccountId.get(opp.AccountId);
                            if(acc.CreatedDate == Date.today()){
                                acc.OwnerId = origenLead.OwnerId;
                                accountsToUpdate.add(acc);
                            }                     
                        }
                    }                  
                }
            }

            if (!accountsToUpdate.isEmpty()) {
                update accountsToUpdate;
            }  

            if (!opportunitiesToUpdate.isEmpty()) {
                update opportunitiesToUpdate;
            }                      
        }
    }

    private static String getSandboxName() {
        System.Domain d = System.DomainParser.parse(URL.getOrgDomainUrl());
        return d.getSandboxName();
    }
}