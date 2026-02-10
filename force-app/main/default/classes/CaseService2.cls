public without sharing class CaseService2 {
    public interface ICaseService2 {
        Map<String, Object> createConsultation131Case(Case case131, Id currentUser);
        Map<String, Object> updateConsultation131Case (Id caseId, String solucionCorrecta, String solucionPicklistOptionCorrecta, Integer rating);
        Map<String, Object> updateResponsibleConsultation131Case (Id caseId, Id newResponsible);
        Map<String, Object> closeConsultation131Case (Id caseId, Integer rating, String caseCommentBody);
        
    }

    public without sharing class CaseService2Impl implements ICaseService2 {

        private   fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork( new List<Schema.SObjectType>{ Case.sObjectType});

        public Map<String, Object> createConsultation131Case(Case case131, Id currentUser) {

            Map<String, Object> resultMap = new Map<String, Object>();
            UserSelector userSelector = new UserSelector();

            SavePoint sp = Database.setSavePoint();

            case131.OwnerId = userSelector.selectById(new Set<Id> {currentUser}).get(0).ManagerId;

            try {
                uow.registerNew(case131);
                uow.commitWork();

                Id newCaseId = case131.Id;
                createAndSendNotificationCreation(case131.Id);

                resultMap.put('success', true);
            } catch(DmlException e) {
                Database.rollback(sp);
                resultMap.put('success', false);
                resultMap.put('message', 'Error al crear el caso: ' + e.getMessage());
                System.debug('The following exception has occurred: ' + e.getMessage());
            }

            return resultMap;
            
        }

        public Map<String, Object> updateConsultation131Case(Id caseId, String solucionCorrecta, String solucionPicklistOptionCorrecta, Integer rating) {
        
            Map<String, Object> resultMap = new Map<String, Object>();
            CaseSelector caseSelector = new CaseSelector();
    
            SavePoint sp = Database.setSavePoint();
            Case caseToUpdate = new Case(
                Id = caseId, 
                Consultation_131_Solution__c = solucionCorrecta,
                Final_Consultation_131_Option__c = solucionPicklistOptionCorrecta,
                Review_Consulta131__c = rating,
                Status = 'Contestado',
                OwnerId = caseSelector.selectById(new Set<Id> {caseId}).get(0).CreatedById);
                                
    
            try {
    
                uow.registerDirty(caseToUpdate);
                uow.commitWork();
    
                createAndSendNotificationResponse(caseId);
    
                resultMap.put('success', true);
            } catch (DmlException e) {
                Database.rollback(sp);
                    resultMap.put('success', false);
                    resultMap.put('message', 'Error al crear el caso: ' + e.getMessage());
                    System.debug('The following exception has occurred: ' + e.getMessage());
            }
    
            return resultMap;
        }

        public Map<String, Object> updateResponsibleConsultation131Case(Id caseId, Id newResponsible){
            Map<String, Object> resultMap = new Map<String, Object>();
    
            SavePoint sp = Database.setSavePoint();
            Case caseToUpdate = new Case( Id = caseId, OwnerId = newResponsible);
    
            try {
                uow.registerDirty(caseToUpdate);
                uow.commitWork();
    
                createAndSendNotificationCreation(caseId);
    
                resultMap.put('success', true);
            } catch (DmlException e) {
                Database.rollback(sp);
                    resultMap.put('success', false);
                    resultMap.put('message', 'Error al crear el caso: ' + e.getMessage());
                    System.debug('The following exception has occurred: ' + e.getMessage());
            }
    
            return resultMap;
        }


        public Map<String, Object> closeConsultation131Case (Id caseId, Integer rating, String caseCommentBody) {
        
            Map<String, Object> resultMap = new Map<String, Object>();
            CaseSelector caseSelector = new CaseSelector();

            SavePoint sp = Database.setSavePoint();
            String status;
           
            status = (rating == null) ? 'Closed' : 'Solventada';
            rating = (rating == null) ? 0 : rating;
            
            Case caseToUpdate = new Case(
                Id = caseId, 
                Review_Solucion_Consulta131__c = rating, 
                Status = status);                 
             
            if (String.isNotBlank(caseCommentBody) && rating != 0) {
                CaseComment caseComment = new CaseComment(ParentId = caseId, CommentBody = caseCommentBody, IsPublished = true);
                insert caseComment;
            }

            if( rating == 0) {
                caseToUpdate.Consultation_131_Solution__c = caseCommentBody;
            }

            try {
                
                uow.registerDirty(caseToUpdate);               
                uow.commitWork();
    
                if(rating == 0) {
                    createAndSendNotificationNullConsultation(caseId);
                }else{
                    createAndSendNotificationCaseComment(caseId, caseCommentBody);
                }
    
                resultMap.put('success', true);
            } catch (DmlException e) {
                Database.rollback(sp);
                    resultMap.put('success', false);
                    resultMap.put('message', 'Error al crear el caso: ' + e.getMessage());
                    System.debug('The following exception has occurred: ' + e.getMessage());
            }
    
            return resultMap;
        }

        private void createAndSendNotificationCreation (Id caseId){
    
            ChatterNotificationService.IChatterNotificationService chatterService = new ChatterNotificationService.ChatterNotificationServiceImpl();
            EmailNotificationService.IEmailNotificationService emailService = new EmailNotificationService.EmailNotificationServiceImpl();
            UserSelector userSelector = new UserSelector();
            CaseSelector caseSelector = new CaseSelector();

            String managerEmail;
            String baseUrl = System.Url.getOrgDomainUrl().toExternalForm();
            String caseUrl = baseUrl + '/' + caseId;
        
            Case c = caseSelector.selectById(new Set<Id> {caseId}).get(0);

           List<User> managerList = userSelector.selectById(new Set<Id> {c.OwnerId});
           if (!managerList.isEmpty()) {
                managerEmail = managerList.get(0).Email;
            } else {
                List<User> legalManagers = userSelector.selectByProfileName('Responsable jurídico');
                if (!legalManagers.isEmpty()) {
                    managerEmail = legalManagers.get(0).Email;
                } else {
                    throw new CustomException('No se ha encontrado ningún usuario con el perfil "Responsable jurídico".');
                }
            }

            String[] toAddresses = new String[] { managerEmail };

            String chatterMessage = 'Nueva Consulta 131 creada.\n' + 
                                    'Explicación: ' + c.Consultation__c + '\n' + 
                                    'Solución Preferida: ' + c.Possible_Correct_Option__c + '\n' + 
                                    'Ver el caso: ' + caseUrl;
    
            String emailSubject = 'Nueva Consulta 131 creada.' ;
            String emailBody = 
                                    'Explicación: ' + c.Consultation__c + '\n' + 
                                    'Solución Preferida: ' + c.Possible_Correct_Option__c + '\n' + 
                                    'Ver el caso: ' + caseUrl;
      
            chatterService.sendChatterPost(c.OwnerId, chatterMessage);
            emailService.sendEmail(toAddresses, emailSubject, emailBody);
    
        }
    
        private void createAndSendNotificationResponse (Id caseId){
            
            ChatterNotificationService.IChatterNotificationService chatterService = new ChatterNotificationService.ChatterNotificationServiceImpl();
            EmailNotificationService.IEmailNotificationService emailService = new EmailNotificationService.EmailNotificationServiceImpl();
            UserSelector userSelector = new UserSelector();
            CaseSelector caseSelector = new CaseSelector();
                        
            String baseUrl = System.Url.getOrgDomainUrl().toExternalForm();
            String caseUrl = baseUrl + '/' + caseId;
    
            Case c = caseSelector.selectById(new Set<Id> {caseId}).get(0);
            Id userIdToNotify = c.OwnerId;
            String userEmail = userSelector.selectById(new Set<Id> {userIdToNotify}).get(0).Email;
            String[] toAddresses = new String[] { userEmail };

            String chatterMessage = 'Nueva Respuesta a tu Consulta 131.\n' + 
            'Solución: ' + c.Consultation_131_Solution__c + '\n' + 
            'Ver el caso: ' + caseUrl;
    
            String emailSubject = 'Nueva Respuesta a tu Consulta 131' ;
            String emailBody = 
                    'Solución: ' + c.Consultation_131_Solution__c + '\n' + 
                    'Ver el caso: ' + caseUrl;
       
            chatterService.sendChatterPost(userIdToNotify, chatterMessage);
            emailService.sendEmail(toAddresses, emailSubject, emailBody);
    
        }

        private void createAndSendNotificationCaseComment(Id caseId, String caseComment){
            ChatterNotificationService.IChatterNotificationService chatterService = new ChatterNotificationService.ChatterNotificationServiceImpl();
            EmailNotificationService.IEmailNotificationService emailService = new EmailNotificationService.EmailNotificationServiceImpl();
            UserSelector userSelector = new UserSelector();
            CaseSelector caseSelector = new CaseSelector();
                        
            String managerEmail;
            Id managerId;
            String baseUrl = System.Url.getOrgDomainUrl().toExternalForm();
            String caseUrl = baseUrl + '/' + caseId;
        
            Case c = caseSelector.selectById(new Set<Id> {caseId}).get(0);

           List<User> managerList = userSelector.selectById(new Set<Id> {c.OwnerId});
           if (!managerList.isEmpty()) {
                managerEmail = managerList.get(0).Email;
                managerId = managerList.get(0).Id;
            } else {
                List<User> legalManagers = userSelector.selectByProfileName('Responsable jurídico');
                if (!legalManagers.isEmpty()) {
                    managerEmail = legalManagers.get(0).Email;
                    managerId = legalManagers.get(0).Id;
                } else {
                    throw new CustomException('No se ha encontrado ningún usuario con el perfil "Responsable jurídico".');
                }
            }

            String[] toAddresses = new String[] { managerEmail};

            String chatterMessage = 'Usuario no conforme con la solucion. Ha añdido un comentario en el caso.\n' + 
            'Ver el caso: ' + caseUrl;
    
            String emailSubject = 'Nuevo Comentario' ;
            String emailBody = 
                    'Comentario: ' + caseComment + '\n' + 
                    'Ver el caso: ' + caseUrl;
       
            chatterService.sendChatterPost(c.OwnerId, caseComment);
            emailService.sendEmail(toAddresses, emailSubject, emailBody);
        }

        private void createAndSendNotificationNullConsultation(Id caseId){  
            ChatterNotificationService.IChatterNotificationService chatterService = new ChatterNotificationService.ChatterNotificationServiceImpl();
            EmailNotificationService.IEmailNotificationService emailService = new EmailNotificationService.EmailNotificationServiceImpl();
            UserSelector userSelector = new UserSelector();
            CaseSelector caseSelector = new CaseSelector();
                        
            String baseUrl = System.Url.getOrgDomainUrl().toExternalForm();
            String caseUrl = baseUrl + '/' + caseId;
    
            Case c = caseSelector.selectById(new Set<Id> {caseId}).get(0);
            Id userIdToNotify = c.OwnerId;
            String userEmail = userSelector.selectById(new Set<Id> {userIdToNotify}).get(0).Email;
            String[] toAddresses = new String[] { userEmail};

            String chatterMessage = 'Tu consulta 131 ha sido cerrada porque se ha considerado inapropiada o nula.\n' + 
            'Ver el caso: ' + caseUrl;
    
            String emailSubject = 'Tu consulta 131 ha sido cerrada' ;
            String emailBody = 'Ver el caso: ' + caseUrl;

            chatterService.sendChatterPost(userIdToNotify, chatterMessage);
            emailService.sendEmail(toAddresses, emailSubject, emailBody);

        }
    }

}