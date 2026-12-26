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
private class OpportunityTriggerHandlerTest {

    @IsTest
    static void testAfterInsert() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opp Insert',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Amount = 50000
        );

        System.Test.startTest();
        insert opp;
        System.Test.stopTest();

        List<Sales_Order__c> salesOrders = [
            SELECT Id, Name, Opportunity__c, Stage__c, Amount__c, OwnerId
            FROM Sales_Order__c
            WHERE Opportunity__c = :opp.Id
        ];

        Assert.areEqual(1, salesOrders.size(), 'A Sales Order should be created on Opportunity insert.');
        Assert.areEqual('SO - Test Opp Insert', salesOrders[0].Name, 'Sales Order name should match pattern.');
        Assert.areEqual('Prospecting', salesOrders[0].Stage__c, 'Stage should match Opportunity.');
        Assert.areEqual(50000, salesOrders[0].Amount__c, 'Amount should match Opportunity.');
    }

    @IsTest
    static void testAfterInsertGuardClause() {
        OpportunityTriggerHandler handler = new OpportunityTriggerHandler();

        System.Test.startTest();
        handler.afterInsert(null);
        handler.afterInsert(new List<Opportunity>());
        System.Test.stopTest();

        Integer count = [SELECT COUNT() FROM Sales_Order__c];
        Assert.areEqual(0, count, 'No Sales Orders should be created for null or empty input.');
    }

    @IsTest
    static void testAfterUpdateChangedFields() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opp Update',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Amount = 10000
        );
        insert opp;

        // Update tracked fields
        opp.Name = 'Test Opp Renamed';
        opp.StageName = 'Closed Won';
        opp.Amount = 25000;

        System.Test.startTest();
        update opp;
        System.Test.stopTest();

        Sales_Order__c updatedSO = [
            SELECT Id, Name, Stage__c, Amount__c, OwnerId
            FROM Sales_Order__c
            WHERE Opportunity__c = :opp.Id
            LIMIT 1
        ];

        Assert.areEqual('SO - Test Opp Renamed', updatedSO.Name, 'Sales Order name should update.');
        Assert.areEqual('Closed Won', updatedSO.Stage__c, 'Sales Order stage should update.');
        Assert.areEqual(25000, updatedSO.Amount__c, 'Sales Order amount should update.');
    }

    @IsTest
    static void testAfterUpdateUnchangedFields() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opp Unchanged',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Amount = 15000
        );
        insert opp;

        // Update an untracked field only (CloseDate)
        opp.CloseDate = Date.today().addDays(60);

        System.Test.startTest();
        update opp;
        System.Test.stopTest();

        Sales_Order__c so = [
            SELECT Id, Name, Stage__c, Amount__c
            FROM Sales_Order__c
            WHERE Opportunity__c = :opp.Id
            LIMIT 1
        ];

        Assert.areEqual('SO - Test Opp Unchanged', so.Name, 'Sales Order name should remain unchanged.');
        Assert.areEqual('Prospecting', so.Stage__c, 'Sales Order stage should remain unchanged.');
        Assert.areEqual(15000, so.Amount__c, 'Sales Order amount should remain unchanged.');
    }

    @IsTest
    static void testBeforeDeleteWithChildren() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opp Delete',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Amount = 20000
        );
        insert opp;

        Sales_Order__c so = [
            SELECT Id
            FROM Sales_Order__c
            WHERE Opportunity__c = :opp.Id
            LIMIT 1
        ];

        // Create a child Sales Order Line record
        Sales_Order_Line__c sol = new Sales_Order_Line__c(
            Name = 'SOL - 1',
            Sales_Order__c = so.Id
        );
        insert sol;

        System.Test.startTest();
        delete opp;
        System.Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Sales_Order_Line__c WHERE Id = :sol.Id], 'Sales Order Line should be deleted.');
        Assert.areEqual(0, [SELECT COUNT() FROM Sales_Order__c WHERE Id = :so.Id], 'Sales Order should be deleted.');
    }

    @IsTest
    static void testBeforeDeleteGuardClause() {
        OpportunityTriggerHandler handler = new OpportunityTriggerHandler();

        System.Test.startTest();
        handler.beforeDelete(null);
        handler.beforeDelete(new Map<Id, Opportunity>());
        System.Test.stopTest();

        // Verifies no exceptions are thrown for null/empty maps
        Assert.isTrue(true, 'Guard clause should exit cleanly.');
    }
}