@isTest
private class RandomizerTest {
    static testmethod void getRandomIntegerTest() {
        Test.startTest();
            Randomizer.getRandomInteger(10);
        Test.stopTest();
    }

    static testmethod void generateComplexPasswordTest() {
        Test.startTest();
            Randomizer.generateComplexPassword(10);
        Test.stopTest();
    }
    
    static testmethod void getRandomCodeTest() {
        Test.startTest();
            Randomizer.getRandomCode(10);
        Test.stopTest();
    }
}