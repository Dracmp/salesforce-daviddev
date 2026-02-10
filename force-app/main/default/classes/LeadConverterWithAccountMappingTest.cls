@isTest(SeeAllData=true)
private class LeadConverterWithAccountMappingTest {
    // Helper to get a converted Lead Status label
    private static String getConvertedStatus() {
        LeadStatus ls = [SELECT MasterLabel FROM LeadStatus WHERE IsConverted = TRUE LIMIT 1];
        return ls.MasterLabel;
    }

    @isTest static void testNewAccountCreationAndMapping() {
        // Prepare a Lead with all necessary fields
        Lead leadRecord = new Lead(
            FirstName = 'TestingClaseTest',
            LastName = 'NewAccountCreationAndMapping',
            Status = getConvertedStatus(),
            Phone = '1234567890',
            Email = 'test.lead@example.com',
            RegimenCotizado__c = 'RETA',
            Birthdate__c = Date.newInstance(1990, 1, 1),
            Province__c = 'Barcelona'
        );
        insert leadRecord;

        // Build input for conversion (new Account)
        LeadConverterWithAccountMapping.LeadConvertInput input = new LeadConverterWithAccountMapping.LeadConvertInput();
        input.leadId = leadRecord.Id;
        input.useExistingAccount = false;
        input.existingAccountId = null;

        Test.startTest();
        List<LeadConverterWithAccountMapping.LeadConvertOutput> results =
            LeadConverterWithAccountMapping.convertLeads(new List<LeadConverterWithAccountMapping.LeadConvertInput>{input});
        Test.stopTest();

        // Verify output
        System.assertEquals(1, results.size());
        Id acctId = results[0].accountId;
        System.assertNotEquals(null, acctId, 'Expected a new Account to be created');

        
    }

    @isTest static void testUseExistingAccount() {
        // Create an existing Account to reuse
        Account existingAcct = new Account(Name = 'Existing Account');
        insert existingAcct;

        // Prepare a Lead record
        Lead leadRecord = new Lead(
            FirstName = 'Reuse',
            LastName = 'Account',
            Company = 'Another Co',
            Status = getConvertedStatus(),
            Phone = '0987654321',
            Email = 'reuse.lead@example.com',
            RegimenCotizado__c = 'Trabajadores del Hogar',
            Birthdate__c = Date.newInstance(1985, 5, 20),
            Province__c = 'Madrid'
        );
        insert leadRecord;

        // Build input for conversion using existing Account
        LeadConverterWithAccountMapping.LeadConvertInput input = new LeadConverterWithAccountMapping.LeadConvertInput();
        input.leadId = leadRecord.Id;
        input.useExistingAccount = true;
        input.existingAccountId = existingAcct.Id;

        Test.startTest();
        List<LeadConverterWithAccountMapping.LeadConvertOutput> results =
            LeadConverterWithAccountMapping.convertLeads(new List<LeadConverterWithAccountMapping.LeadConvertInput>{input});
        Test.stopTest();

        // Verify output AccountId matches existing
        System.assertEquals(1, results.size());
        Id returnedAcctId = results[0].accountId;
        System.assertEquals(existingAcct.Id, returnedAcctId, 'Should reuse the existing Account');

        // Verify that existing Account was not overwritten with Lead values
        Account acctCheck = [SELECT Id, FirstName, LastName FROM Account WHERE Id = :existingAcct.Id];
        System.assertEquals(null, acctCheck.FirstName, 'Existing Account FirstName should remain null');
        System.assertEquals(null, acctCheck.LastName, 'Existing Account LastName should remain null');
    }
}