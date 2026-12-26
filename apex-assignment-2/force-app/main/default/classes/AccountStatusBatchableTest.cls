/**
 * This class contains unit tests for validating the behavior of Apex classes
 * and triggers.
 *
 * Unit tests are class methods that verify whether a particular piece
 * of code is working properly. Unit test methods take no arguments,
 * commit no data to the database, and are flagged with the testMethod
 * keyword in the method definition.
 *
 * All test methods in an org are executed whenever Apex code is deployed
 * to a production org to confirm correctness, ensure code
 * coverage, and prevent regressions. All Apex classes are
 * required to have at least 75% code coverage in order to be deployed
 * to a production org. In addition, all triggers must have some code coverage.
 * 
 * The @isTest class annotation indicates this class only contains test
 * methods. Classes defined with the @isTest annotation do not count against
 * the org size limit for all Apex scripts.
 *
 * See the Apex Language Reference for more information about Testing and Code Coverage.
 */
@IsTest
private class AccountStatusBatchableTest {

    @TestSetup
    static void setupTestData() {
        List<Account> accounts = new List<Account>{
            new Account(Name = 'Active No Activity', Account_Status__c = 'Active'),
            new Account(Name = 'Null Status No Activity', Account_Status__c = null),
            new Account(Name = 'Active Old Activity', Account_Status__c = 'Active'),
            new Account(Name = 'Active Recent Activity', Account_Status__c = 'Active')
        };
        insert accounts;

        // Task older than 90 days -> Account should become Inactive
        Task oldTask = new Task(
            WhatId = accounts[2].Id,
            Subject = 'Old Call',
            Status = 'Completed',
            ActivityDate = Date.today().addDays(-100)
        );

        // Task within last 90 days -> Account should stay Active
        Task recentTask = new Task(
            WhatId = accounts[3].Id,
            Subject = 'Recent Call',
            Status = 'Completed',
            ActivityDate = Date.today().addDays(-10)
        );

        insert new List<Task>{ oldTask, recentTask };
    }

    @IsTest
    static void testAccountStatusBatch() {
        System.Test.startTest();
        Database.executeBatch(new AccountStatusBatchable(), 200);
        System.Test.stopTest();

        Map<String, Account> resultsByName = new Map<String, Account>();
        for (Account acc : [SELECT Name, Account_Status__c FROM Account]) {
            resultsByName.put(acc.Name, acc);
        }

        Assert.areEqual(
            'Inactive',
            resultsByName.get('Active No Activity').Account_Status__c,
            'Active account with no activity should become Inactive.'
        );
        Assert.areEqual(
            'Inactive',
            resultsByName.get('Null Status No Activity').Account_Status__c,
            'Account with null status and no activity should become Inactive.'
        );
        Assert.areEqual(
            'Inactive',
            resultsByName.get('Active Old Activity').Account_Status__c,
            'Active account with activity older than 90 days should become Inactive.'
        );
        Assert.areEqual(
            'Active',
            resultsByName.get('Active Recent Activity').Account_Status__c,
            'Active account with recent activity should remain Active.'
        );
    }
}