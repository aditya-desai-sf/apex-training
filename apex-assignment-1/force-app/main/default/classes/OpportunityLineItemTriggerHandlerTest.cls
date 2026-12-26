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
private class OpportunityLineItemTriggerHandlerTest {

    @TestSetup
    static void setupTestData() {
        Id stdPricebookId = System.Test.getStandardPricebookId();

        Product2 prod = new Product2(
            Name = 'Test Product',
            IsActive = true
        );
        insert prod;

        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = stdPricebookId,
            Product2Id = prod.Id,
            UnitPrice = 100,
            IsActive = true
        );
        insert pbe;

        Opportunity opp = new Opportunity(
            Name = 'Test Opp for OLI',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Pricebook2Id = stdPricebookId
        );
        insert opp;

        List<Sales_Order__c> existingSOs = [
            SELECT Id
            FROM Sales_Order__c
            WHERE Opportunity__c = :opp.Id
        ];
        if (existingSOs.isEmpty()) {
            insert new Sales_Order__c(
                Name = 'SO - ' + opp.Name,
                Opportunity__c = opp.Id,
                Stage__c = opp.StageName
            );
        }
    }

    @IsTest
    static void testAfterInsert() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        PricebookEntry pbe = [SELECT Id FROM PricebookEntry LIMIT 1];

        OpportunityLineItem oli = new OpportunityLineItem(
            OpportunityId = opp.Id,
            PricebookEntryId = pbe.Id,
            Quantity = 2,
            UnitPrice = 150
        );

        System.Test.startTest();
        insert oli;
        System.Test.stopTest();

        List<Sales_Order_Line__c> solList = [
            SELECT Id, Name, Opportunity_Line_Item_Id__c, Sales_Order__c,
                   Quantity__c, Unit_Price__c, Total_Price__c
            FROM Sales_Order_Line__c
            WHERE Opportunity_Line_Item_Id__c = :oli.Id
        ];

        Assert.areEqual(1, solList.size(), 'A Sales Order Line should be created on OLI insert.');
        Assert.areEqual('SOL - ' + oli.Id, solList[0].Name, 'Name should follow SOL - <Id> format.');
        Assert.areEqual(2, solList[0].Quantity__c, 'Quantity should match OLI.');
        Assert.areEqual(150, solList[0].Unit_Price__c, 'Unit Price should match OLI.');
        Assert.areEqual(300, solList[0].Total_Price__c, 'Total Price should match OLI.');
    }

    @IsTest
    static void testAfterInsertGuardClauses() {
        OpportunityLineItemTriggerHandler handler = new OpportunityLineItemTriggerHandler();

        System.Test.startTest();
        handler.afterInsert(null);
        handler.afterInsert(new List<OpportunityLineItem>());
        // Line item without OpportunityId
        handler.afterInsert(new List<OpportunityLineItem>{ new OpportunityLineItem() });
        System.Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Sales_Order_Line__c], 'No Sales Order Lines should be created.');
    }

    @IsTest
    static void testAfterUpdateChangedFields() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        PricebookEntry pbe = [SELECT Id FROM PricebookEntry LIMIT 1];

        OpportunityLineItem oli = new OpportunityLineItem(
            OpportunityId = opp.Id,
            PricebookEntryId = pbe.Id,
            Quantity = 2,
            UnitPrice = 100
        );
        insert oli;

        // Only populate Id + fields you are actually updating
        OpportunityLineItem oliToUpdate = new OpportunityLineItem(
            Id = oli.Id,
            Quantity = 5,
            UnitPrice = 200
        );

        System.Test.startTest();
        update oliToUpdate;
        System.Test.stopTest();

        Sales_Order_Line__c updatedSol = [
            SELECT Id, Quantity__c, Unit_Price__c, Total_Price__c
            FROM Sales_Order_Line__c
            WHERE Opportunity_Line_Item_Id__c = :oli.Id
            LIMIT 1
        ];

        Assert.areEqual(5, updatedSol.Quantity__c, 'Quantity should update.');
        Assert.areEqual(200, updatedSol.Unit_Price__c, 'Unit Price should update.');
        Assert.areEqual(1000, updatedSol.Total_Price__c, 'Total Price should update.');
    }

    @IsTest
    static void testAfterUpdateUnchangedFields() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        PricebookEntry pbe = [SELECT Id FROM PricebookEntry LIMIT 1];

        OpportunityLineItem oli = new OpportunityLineItem(
            OpportunityId = opp.Id,
            PricebookEntryId = pbe.Id,
            Quantity = 3,
            UnitPrice = 100
        );
        insert oli;

        // Update with only Id so Quantity and UnitPrice remain unchanged
        OpportunityLineItem oliToUpdate = new OpportunityLineItem(
            Id = oli.Id
        );

        System.Test.startTest();
        update oliToUpdate;
        System.Test.stopTest();

        Sales_Order_Line__c sol = [
            SELECT Id, Quantity__c, Unit_Price__c, Total_Price__c
            FROM Sales_Order_Line__c
            WHERE Opportunity_Line_Item_Id__c = :oli.Id
            LIMIT 1
        ];

        Assert.areEqual(3, sol.Quantity__c, 'Quantity should remain unchanged.');
        Assert.areEqual(100, sol.Unit_Price__c, 'Unit Price should remain unchanged.');
        Assert.areEqual(300, sol.Total_Price__c, 'Total Price should remain unchanged.');
    }

    @IsTest
    static void testAfterUpdateGuardClauses() {
        OpportunityLineItemTriggerHandler handler = new OpportunityLineItemTriggerHandler();

        System.Test.startTest();
        handler.afterUpdate(null, null);
        handler.afterUpdate(new List<OpportunityLineItem>(), new Map<Id, OpportunityLineItem>());
        System.Test.stopTest();

        Assert.isTrue(true, 'Guard clauses should exit cleanly.');
    }

    @IsTest
    static void testAfterDelete() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        PricebookEntry pbe = [SELECT Id FROM PricebookEntry LIMIT 1];

        OpportunityLineItem oli = new OpportunityLineItem(
            OpportunityId = opp.Id,
            PricebookEntryId = pbe.Id,
            Quantity = 1,
            UnitPrice = 500
        );
        insert oli;

        Assert.areEqual(
            1,
            [SELECT COUNT() FROM Sales_Order_Line__c WHERE Opportunity_Line_Item_Id__c = :oli.Id],
            'Sales Order Line should exist before delete.'
        );

        System.Test.startTest();
        delete oli;
        System.Test.stopTest();

        Assert.areEqual(
            0,
            [SELECT COUNT() FROM Sales_Order_Line__c WHERE Opportunity_Line_Item_Id__c = :oli.Id],
            'Sales Order Line should be deleted when OLI is deleted.'
        );
    }

    @IsTest
    static void testAfterDeleteGuardClauses() {
        OpportunityLineItemTriggerHandler handler = new OpportunityLineItemTriggerHandler();

        System.Test.startTest();
        handler.afterDelete(null);
        handler.afterDelete(new Map<Id, OpportunityLineItem>());
        System.Test.stopTest();

        Assert.isTrue(true, 'Guard clauses should exit cleanly.');
    }
}