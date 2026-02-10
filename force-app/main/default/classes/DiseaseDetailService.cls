public without sharing class DiseaseDetailService {
    public interface IDiseaseDetailService{

        Map<String, Object> getDiseasesForCIP (String param);
        Map<String, Object> createMainDisease (Id mainDiseaseId, Id interviewId, String contingencia);
        Map<String, Object> createMainDiseaseNotFound (Map<String, Object> diseaseNotFoundMap, Id interviewId, String contingencia);
        Map<String, Object> createSecondaryDiseases (List<Map<Object, Object>> secondaryDiseasesMap, List<Map<String, Object>> inputDiseaseNotFoundMap,Id interviewId, String contingencia);
        Map<String, Object> createDiseasesFromOppForm(
            DiseaseDetail__c diseaseDetail, 
            Id mainDiseaseId, 
            Map<String, Object> diseaseNotFoundMap, 
            List<Map<Object, Object>> secondaryDiseasesMap, List<Map<String, Object>> inputDiseaseNotFoundMap
        );
        
        void associateDiseaseDetailToOpportunity(Id oppId, List<DiseaseDetail__c> diseaseDetails);
        void associateDiseaseDetailToAccount(Id accountId, List<DiseaseDetail__c> diseaseDetails);
        void associateDiseaseDetailToValoration(Id valorationId, List<DiseaseDetail__c> diseaseDetails);
        Map<String, Object> createDiseaseFromWeb(List<DiseaseDetail__c> diseasesList);
    }

    public without sharing class DiseaseDetailServiceImpl implements IDiseaseDetailService {

        public Map<String, Object> getDiseasesForCIP(String param){
            DiseaseSelector diseaseSelector = new DiseaseSelector();
            Map<String, Object> resultMap = new Map<String, Object>();
    
          
            List<List<SObject>> soslResults = diseaseSelector.getAllDiseaseByParam(param);
            List<Disease__c> allDiseases = (List<Disease__c>) soslResults[0];
            Map<Id, Disease__c> diseaseMap = new Map<Id, Disease__c>(allDiseases);
    
            resultMap.put('diseases', diseaseMap);
            resultMap.put('found', !diseaseMap.isEmpty());

            return resultMap;
        }
        
        public Map<String, Object> createMainDisease (Id mainDiseaseId, Id interviewId, String contingencia) {

            Map<String, Object> resultMap = new Map<String, Object>();
            DiseaseSelector diseaseSelector = new DiseaseSelector();
        
            Savepoint sp = Database.setSavePoint();
           
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ DiseaseDetail__c.sObjectType});

            try {

                Disease__c disease = diseaseSelector.getDiseaseById(new Set<Id>{mainDiseaseId}).get(0);

                if (disease == null ) {
                    resultMap.put('success', false);
                    resultMap.put('message', 'No se encontró ninguna enfermedad con el ID proporcionado.');
                    return resultMap;
                }
                
                DiseaseDetail__c newDiseaseDetail = new DiseaseDetail__c( 
                    Disease__c = disease.Id,
                    Name = disease.Name,
                    Respuestas_Calculadora__c = interviewId,
                    Contingency__c = contingencia,
                    Main_Disease__c = true
                );

                uow.registerNew(newDiseaseDetail);
                uow.commitWork();
                resultMap.put('success', true);
        
            } catch(DmlException e) {
                resultMap.put('success', false);
                resultMap.put('error', 'Ocurrió un error al registrar la enfermedad: ' + e.getMessage());
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        
            return resultMap;
        }
        
        public Map<String, Object> createMainDiseaseNotFound(Map<String, Object> diseaseNotFoundMap, Id interviewId, String contingencia) {

            Map<String, Object> resultMap = new Map<String, Object>();
            DiseaseSelector diseaseSelector = new DiseaseSelector();

            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ DiseaseDetail__c.sObjectType});

            SavePoint sp = Database.setSavePoint();

            String input = (String) diseaseNotFoundMap.get('input');
            String speciality = (String) diseaseNotFoundMap.get('speciality');

            Disease__c disease = diseaseSelector.selectBySpeciality(new Set<String>{speciality}).get(0);
            DiseaseDetail__c newDiseaseDetail = new DiseaseDetail__c( 
                Disease__c = disease.Id,
                Name = disease.Name,
                Respuestas_Calculadora__c = interviewId,
                Contingency__c = contingencia,
                Intention__c = input,
                Main_Disease__c = true);

            try {
                uow.registerNew(newDiseaseDetail);
                uow.commitWork();
                resultMap.put('success', true);
            } catch(DmlException e) {
                resultMap.put('success', false);
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }

            return resultMap;
        }

        public Map<String, Object> createSecondaryDiseases (List<Map<Object, Object>> secondaryDiseasesMap, List<Map<String, Object>> inputDiseaseNotFoundMap,Id interviewId, String contingencia) {

            Map<String, Object> resultMap = new Map<String, Object>();
            Set<Id> secondaryIdSet = new Set<Id>();
            List<Disease__c> lstSecodnaryDisease = new List<Disease__c>();
            List<Disease__c> lstSecodnaryDiseaseNotFound = new List<Disease__c>();
            List<DiseaseDetail__c> lstDiseaseDetail = new List<DiseaseDetail__c>();
            List<DiseaseDetail__c> lstDiseaseDetailNotFound = new List<DiseaseDetail__c>();
            Set<String> specialities = new Set<String>();
            Set<String> inputs = new Set<String>();
            Map<String, Disease__c> diseaseBySpecialityNameMap = new Map<String, Disease__c>();
            DiseaseSelector diseaseSelector = new DiseaseSelector();

            
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ DiseaseDetail__c.sObjectType });

            SavePoint sp = Database.setSavePoint();
            
            try {

                if(secondaryDiseasesMap != null && !secondaryDiseasesMap.isEmpty()){
                    
                    for(Map<Object, Object> secondaryDisease : secondaryDiseasesMap) {
                        if (secondaryDisease.containsKey('value')) {
                            secondaryIdSet.add((Id)secondaryDisease.get('value'));
                        }
                    }

                    lstSecodnaryDisease = DiseaseSelector.getDiseaseById(secondaryIdSet);

                    for (Disease__c disease : lstSecodnaryDisease) {  
                        DiseaseDetail__c newDiseaseDetail = new DiseaseDetail__c(
                            Disease__c = disease.Id,
                            Name = disease.Name,
                            Respuestas_Calculadora__c = interviewId,
                            Contingency__c = contingencia,
                            Main_Disease__c = false);
                            
                        lstDiseaseDetail.add(newDiseaseDetail);
                    }
                
                    uow.registerNew(lstDiseaseDetail);
                }

                if(inputDiseaseNotFoundMap != null && !inputDiseaseNotFoundMap.isEmpty()) {
                
                    for (Map<String, Object> diseaseNotFound : inputDiseaseNotFoundMap) {
                        specialities.add(String.valueOf(diseaseNotFound.get('speciality')));
                    }
                 
                    lstSecodnaryDiseaseNotFound = diseaseSelector.selectBySpeciality(specialities);
       
                    for (Disease__c disease : lstSecodnaryDiseaseNotFound) {
                        diseaseBySpecialityNameMap.put(disease.Name, disease);
                    }

                    for (Map<String, Object> diseaseNotFound : inputDiseaseNotFoundMap) {
                        String speciality = String.valueOf(diseaseNotFound.get('speciality'));
                        String input = String.valueOf(diseaseNotFound.get('input'));
            
                        if (diseaseBySpecialityNameMap.containsKey(speciality)) {
                            Disease__c disease = diseaseBySpecialityNameMap.get(speciality);
                            DiseaseDetail__c newDiseaseDetailNotFound = new DiseaseDetail__c(
                                Disease__c = disease.Id,
                                Name = disease.Name,
                                Respuestas_Calculadora__c = interviewId,
                                Contingency__c = contingencia,
                                Intention__c = input,
                                Main_Disease__c = false
                            );
                
                            lstDiseaseDetailNotFound.add(newDiseaseDetailNotFound);
                        }
                    }
                
                    if (!lstDiseaseDetailNotFound.isEmpty()) {
                        uow.registerNew(lstDiseaseDetailNotFound);
                    }
                }
                
                uow.commitWork();
                resultMap.put('success', true);

            } catch (DmlException e) {
              
                Database.rollback(sp);
                resultMap.put('success', false);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }

            return resultMap;
        }

        public void associateDiseaseDetailToAccount(Id accountId, List<DiseaseDetail__c> diseaseDetails) {
            if (accountId != null && diseaseDetails != null && !diseaseDetails.isEmpty()) {
                fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                    new List<Schema.SObjectType>{ DiseaseDetail__c.sObjectType }
                );
                SavePoint sp = Database.setSavePoint();
                try {
                    for (DiseaseDetail__c ds : diseaseDetails) {
                        ds.Account__c = accountId;
                        uow.registerDirty(ds);
                    }
                    uow.commitWork();
                } catch (DmlException e) {
                    Database.rollback(sp);
                    System.debug('The following exception has occurred: ' + e.getMessage());
                }
            }
        }
        

        public void associateDiseaseDetailToOpportunity(Id oppId, List<DiseaseDetail__c> diseaseDetails) {
            if (oppId != null && diseaseDetails != null && !diseaseDetails.isEmpty()) {
                fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                    new List<Schema.SObjectType>{ DiseaseDetail__c.sObjectType }
                );
                SavePoint sp = Database.setSavePoint();
                try {
                    for (DiseaseDetail__c ds : diseaseDetails) {
                        ds.Opportunity__c = oppId;
                        uow.registerDirty(ds);
                    }
                    uow.commitWork();
                } catch (DmlException e) {
                    Database.rollback(sp);
                    System.debug('The following exception has occurred: ' + e.getMessage());
                }
            }
        }

        public Map<String, Object> createDiseasesFromOppForm( DiseaseDetail__c diseaseDetail, Id mainDiseaseId, 
            Map<String, Object> diseaseNotFoundMap, 
            List<Map<Object, Object>> secondaryDiseasesMap, List<Map<String, Object>> inputDiseaseNotFoundMap) {
            Map<String, Object> resultMap = new Map<String, Object>();
            DiseaseSelector diseaseSelector = new DiseaseSelector();

            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                new List<Schema.SObjectType>{ DiseaseDetail__c.sObjectType }
            );
            SavePoint sp = Database.setSavePoint();
        
            DiseaseDetail__c newDiseaseDetailMain = null;
            DiseaseDetail__c newDiseaseDetailMainNotFound = null;
        
            try {
                if (inputDiseaseNotFoundMap != null && !inputDiseaseNotFoundMap.isEmpty()) {
                    Map<String, Object> firstElement = inputDiseaseNotFoundMap.get(0);
                
                    if (firstElement != null && firstElement.containsKey('type') && firstElement.get('type') == 'primary') {
                        String input = (String) diseaseNotFoundMap.get('input');
                        String speciality = (String) diseaseNotFoundMap.get('speciality');
                
                        List<Disease__c> diseases = diseaseSelector.selectBySpeciality(new Set<String>{speciality});
                        if (diseases.isEmpty()) {
                            throw new AuraHandledException('No se encontró ninguna enfermedad para la especialidad proporcionada: ' + speciality);
                        }
                
                        Disease__c diseaseNotFound = diseases.get(0);
                
                        newDiseaseDetailMainNotFound = new DiseaseDetail__c(
                            Disease__c = diseaseNotFound.Id,
                            Name = diseaseNotFound.Name,
                            Intention__c = input,
                            Main_Disease__c = true,
                            Account__c = diseaseDetail.Account__c,
                            Opportunity__c = diseaseDetail.Opportunity__c,
                            Valoracion__c = diseaseDetail.Valoracion__c
                        );
          
                        uow.registerNew(newDiseaseDetailMainNotFound);
                    }

                } else {
                    //Main
                    Disease__c diseaseMain = diseaseSelector.getDiseaseById(new Set<Id>{mainDiseaseId}).get(0);

                    if (diseaseMain == null ) {
                        resultMap.put('success', false);
                        resultMap.put('message', 'No se encontró ninguna enfermedad con el ID proporcionado.');
                        return resultMap;
                    }

                    newDiseaseDetailMain = new DiseaseDetail__c(
                        Disease__c = diseaseMain.Id,
                        Name = diseaseMain.Name,
                        Main_Disease__c = true,
                        Account__c = diseaseDetail.Account__c,
                        Opportunity__c = diseaseDetail.Opportunity__c,
                        Valoracion__c = diseaseDetail.Valoracion__c
                    );
          
                    uow.registerNew(newDiseaseDetailMain);

                    //Secondary

                    Set<Id> secondaryIdSet = new Set<Id>();
                    List<Disease__c> lstSecodnaryDisease = new List<Disease__c>();
                    List<Disease__c> lstSecodnaryDiseaseNotFound = new List<Disease__c>();
                    List<DiseaseDetail__c> lstDiseaseDetail = new List<DiseaseDetail__c>();
                    List<DiseaseDetail__c> lstDiseaseDetailNotFound = new List<DiseaseDetail__c>();
                    Set<String> specialities = new Set<String>();
                    Set<String> inputs = new Set<String>();
                    Map<String, Disease__c> diseaseBySpecialityNameMap = new Map<String, Disease__c>();

                    if(secondaryDiseasesMap != null && !secondaryDiseasesMap.isEmpty()){
                    
                        for(Map<Object, Object> secondaryDisease : secondaryDiseasesMap) {
                            if (secondaryDisease.containsKey('value')) {
                                secondaryIdSet.add((Id)secondaryDisease.get('value'));
                            }
                        }
    
                        lstSecodnaryDisease = DiseaseSelector.getDiseaseById(secondaryIdSet);
    
                        for (Disease__c disease : lstSecodnaryDisease) {  
                            DiseaseDetail__c newDiseaseDetail = new DiseaseDetail__c(
                                Disease__c = disease.Id,
                                Name = disease.Name,
                                Main_Disease__c = false,
                                Account__c = diseaseDetail.Account__c,
                                Opportunity__c = diseaseDetail.Opportunity__c,
                                Valoracion__c = diseaseDetail.Valoracion__c);
                                
                            lstDiseaseDetail.add(newDiseaseDetail);
                        }
                    
                        uow.registerNew(lstDiseaseDetail);
                    }
    
                    if(inputDiseaseNotFoundMap != null && !inputDiseaseNotFoundMap.isEmpty()) {
                    
                        for (Map<String, Object> diseaseNotFound : inputDiseaseNotFoundMap) {
                            specialities.add(String.valueOf(diseaseNotFound.get('speciality')));
                        }
                     
                        lstSecodnaryDiseaseNotFound = diseaseSelector.selectBySpeciality(specialities);
           
                        for (Disease__c disease : lstSecodnaryDiseaseNotFound) {
                            diseaseBySpecialityNameMap.put(disease.Name, disease);
                        }
    
                        for (Map<String, Object> diseaseNotFound : inputDiseaseNotFoundMap) {
                            String speciality = String.valueOf(diseaseNotFound.get('speciality'));
                            String input = String.valueOf(diseaseNotFound.get('input'));
                
                            if (diseaseBySpecialityNameMap.containsKey(speciality)) {
                                Disease__c disease = diseaseBySpecialityNameMap.get(speciality);
                                DiseaseDetail__c newDiseaseDetailNotFound = new DiseaseDetail__c(
                                    Disease__c = disease.Id,
                                    Name = disease.Name,
                                    Intention__c = input,
                                    Main_Disease__c = false,
                                    Account__c = diseaseDetail.Account__c,
                                    Opportunity__c = diseaseDetail.Opportunity__c,
                                    Valoracion__c = diseaseDetail.Valoracion__c
                                );
                    
                                lstDiseaseDetailNotFound.add(newDiseaseDetailNotFound);
                            }
                        }
                    
                        if (!lstDiseaseDetailNotFound.isEmpty()) {
                            uow.registerNew(lstDiseaseDetailNotFound);
                        }
                    }
                }

                uow.commitWork();
                resultMap.put('success', true);
                if(newDiseaseDetailMain != null) {
                    resultMap.put('diseaseDetailId', newDiseaseDetailMain.Id);
                } else if(newDiseaseDetailMainNotFound != null) {
                    resultMap.put('diseaseDetailId', newDiseaseDetailMainNotFound.Id);
                }
        
            } catch(DmlException e) {
                resultMap.put('success', false);
                resultMap.put('error', 'Ocurrió un error al registrar la enfermedad: ' + e.getMessage());
                Database.rollback(sp);
                System.debug('The following exception has occurred: ' + e.getMessage());
            }
        
            return resultMap;
        }
        
        public Map<String, Object> createDiseaseFromWeb(List<DiseaseDetail__c> diseasesList){ 
            Map<String, Object> result = new Map<String, Object>();
            
            fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
            new List<Schema.SObjectType>{ DiseaseDetail__c.sObjectType});
            
            try {
                uow.registerNew(diseasesList);
                uow.commitWork();
                result.put('success', true);
            } catch(Exception e) {
                result.put('success', false);
                result.put('error', e.getMessage());
            }
            return result;
        }               
        
        public void associateDiseaseDetailToValoration(Id valorationId, List<DiseaseDetail__c> diseaseDetails) {
            if (valorationId != null && diseaseDetails != null && !diseaseDetails.isEmpty()) {
                fflib_ISObjectUnitOfWork uow = new fflib_SObjectUnitOfWork(
                    new List<Schema.SObjectType>{ DiseaseDetail__c.sObjectType }
                );
                try {
                    for (DiseaseDetail__c ds : diseaseDetails) {
                        ds.Valoracion__c = valorationId;
                        uow.registerDirty(ds);
                    }
                    uow.commitWork();
                } catch (DmlException e) {
                    System.debug('The following exception has occurred: ' + e.getMessage());
                }
            }
        }  
    }
}