@isTest
public without sharing class UnitTestHelper {

    public static void createDiscountSettings() {
        DiscountSettings__c defaultSettings = DiscountSettings__c.getOrgDefaults();
        defaultSettings.Discount__c = 20;
        defaultSettings.DiscountCodeLength__c = 5;
        defaultSettings.MaxRedemptions__c = 1;
        upsert defaultSettings;
    }
}