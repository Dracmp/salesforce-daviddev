public with sharing class LeadConverterWithAccountMapping {

    // Entrada desde Flow
    public class LeadConvertInput {
        @InvocableVariable(required=true)
        public Id leadId;

        @InvocableVariable
        public Id existingAccountId;

        @InvocableVariable
        public Boolean useExistingAccount;
    }

    // Salida hacia Flow
    public class LeadConvertOutput {
        @InvocableVariable
        public Id accountId;
    }

    @InvocableMethod(label='Convert Lead (with optional existing account and mapped new account)')
    public static List<LeadConvertOutput> convertLeads(List<LeadConvertInput> inputs) {
        List<LeadConvertOutput> outputs = new List<LeadConvertOutput>();

        for (LeadConvertInput input : inputs) {
            LeadConvertOutput output = new LeadConvertOutput();

            // Obtener campos del Lead para mapeo futuro
            Lead leadRecord = [
                SELECT Id, FirstName, LastName, Phone, Email, Company, RegimenCotizado__c, Birthdate__c, Province__c
                FROM Lead
                WHERE Id = :input.leadId
                LIMIT 1
            ];

            // Configurar conversión
            Database.LeadConvert leadConvert = new Database.LeadConvert();
            leadConvert.setLeadId(input.leadId);
            leadConvert.setConvertedStatus('Convertido'); // Asegúrate que esté habilitado en Setup
            leadConvert.setDoNotCreateOpportunity(true); // Nunca crear Opportunity

            // Si hay cuenta existente, usarla
            if (input.useExistingAccount == true && input.existingAccountId != null) {
                leadConvert.setAccountId(input.existingAccountId);
            }

            // Ejecutar conversión
            Database.LeadConvertResult result = Database.convertLead(leadConvert);

            if (!result.isSuccess()) {
                throw new AuraHandledException('Error al convertir el Lead: ' + result.getErrors()[0].getMessage());
            }

            Id finalAccountId = result.getAccountId();

            // Si es una nueva cuenta, mapeamos campos del Lead
            if (input.useExistingAccount == false || input.existingAccountId == null) {
                if (finalAccountId != null) {
                    Account acct = [SELECT Id, IsPersonAccount FROM Account WHERE Id = :finalAccountId LIMIT 1];

                    if (acct.IsPersonAccount) {
                        acct.FirstName = leadRecord.FirstName;
                        acct.LastName = leadRecord.LastName;
                        acct.Phone = leadRecord.Phone;
                        acct.Description = 'Cuenta creada desde conversión de Lead: ' + leadRecord.Id;
                        acct.PersonEmail = leadRecord.Email;
                        acct.PersonBirthdate = leadRecord.Birthdate__c;
                        if(leadRecord.Province__c == 'Barcelona'){
                           acct.Province__pc = '08'; 
                        }else if(leadRecord.Province__c == 'Madrid'){
                           acct.Province__pc = '28';
                        }else{
                           acct.Province__pc = leadRecord.Province__c;
                        }
                    }
                    
                    List<String> lstAccountRegimeValues = String.isNotBlank(leadRecord.RegimenCotizado__c)? leadRecord.RegimenCotizado__c.split(';'): new List<String>();
                    List<String> MapRegimeValues = new List<String>();
                    Map<String, String> regimenMap = new Map<String, String>{
                        'Régimen General'            => '01',
                        'RETA'                       => '02',
                        'Trabajadores del Hogar'     => '03',
                        'Régimen del Mar'            => '04',
                        'Funcionario - Clases Pasivas'=> '05'
                    };
                    
                    for (String reg : lstAccountRegimeValues) {
                        MapRegimeValues.add(
                            regimenMap.containsKey(reg) 
                            ? regimenMap.get(reg) 
                            : null
                        );
                    }
                    // Asignamos sólo si hay valores
                    acct.R_gimen_SS__c = !MapRegimeValues.isEmpty() ? String.join(MapRegimeValues, ';') : null;
                    
                    update acct; 
                }
            }

            // Retornar el AccountId al Flow
            output.accountId = finalAccountId;
            outputs.add(output);
        }

        return outputs;
    }
}