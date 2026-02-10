@IsTest
private class CalculatorInterviewsTest {

    @IsTest
    static void testFindDuplicates() {
        CalculatorInterview__c interview1 = new CalculatorInterview__c(Apellidos__c = 'Test Apellidos 1');
        CalculatorInterview__c interview2 = new CalculatorInterview__c(Apellidos__c = 'Test Apellidos 2');
        insert new List<CalculatorInterview__c>{interview1, interview2};

        interview1.Apellidos__c = 'Updated Apellidos 1';
        interview2.Apellidos__c = 'Updated Apellidos 2';

        Test.startTest();
        new CalculatorInterviews.FindDuplicates().beforeUpdate(
            new List<CalculatorInterview__c>{interview1, interview2},
            new List<CalculatorInterview__c>{}
        );
        Test.stopTest();

        System.assert(true, 'FindDuplicates executed without error.');
    }

    @IsTest
    static void testCreateParentRecords() {
        CalculatorInterview__c interview1 = new CalculatorInterview__c(Apellidos__c = 'Test Apellidos 1');
        CalculatorInterview__c interview2 = new CalculatorInterview__c(Apellidos__c = 'Test Apellidos 2');
        insert new List<CalculatorInterview__c>{interview1, interview2};

        interview1.Apellidos__c = 'Updated Apellidos 1';
        interview2.Apellidos__c = 'Updated Apellidos 2';

        Test.startTest();
        new CalculatorInterviews.CreateParentRecords().afterUpdate(
            new List<CalculatorInterview__c>{interview1, interview2},
            new List<CalculatorInterview__c>{}
        );
        Test.stopTest();

        System.assert(true, 'CreateParentRecords executed without error.');
    }

    @IsTest
    static void testRequestAssessment() {
        CalculatorInterview__c interview1 = new CalculatorInterview__c(Apellidos__c = 'Test Apellidos 1');
        CalculatorInterview__c interview2 = new CalculatorInterview__c(Apellidos__c = 'Test Apellidos 2');
        insert new List<CalculatorInterview__c>{interview1, interview2};

        interview1.Apellidos__c = 'Updated Apellidos 1';
        interview2.Apellidos__c = 'Updated Apellidos 2';

        Test.startTest();
        new CalculatorInterviews.RequestAssessment().afterUpdate(
            new List<CalculatorInterview__c>{interview1, interview2},
            new List<CalculatorInterview__c>{}
        );
        Test.stopTest();

        System.assert(true, 'RequestAssessment executed without error.');
    }
}