public with sharing class OpportunityLineItemTriggerHandler {
    public OpportunityLineItemTriggerHandler() {

    }

    public void afterInsert(List<OpportunityLineItem> newOppLineItems) {
        if (newOppLineItems == null || newOppLineItems.isEmpty()) {
            return;
        }

        Set<Id> oppIds = new Set<Id>();
        for (OpportunityLineItem item : newOppLineItems) {
            if (item.OpportunityId != null) {
                oppIds.add(item.OpportunityId);
            }
        }

        if (oppIds.isEmpty()) {
            return;
        }

        List<Sales_Order__c> relatedRecords = [
            SELECT Id, Opportunity__c, Stage__c, Amount__c, OwnerId
            FROM Sales_Order__c
            WHERE Opportunity__c IN :oppIds
        ];

        Map<Id, Sales_Order__c> salesOrderMap = new Map<Id, Sales_Order__c>();
        for (Sales_Order__c so : relatedRecords) {
            salesOrderMap.put(so.Opportunity__c, so);
        }

        List<Sales_Order_Line__c> recordsToInsert = new List<Sales_Order_Line__c>();

        for (OpportunityLineItem item : newOppLineItems) {
            Sales_Order__c salesOrder = salesOrderMap.get(item.OpportunityId);

            // Only create a line item if a parent Sales Order exists
            if (salesOrder != null) {
                Sales_Order_Line__c newSalesOrderLineItem = new Sales_Order_Line__c();
                newSalesOrderLineItem.Name = 'SOL - ' + item.Id; // Remove this line if Name is an Auto-Number
                newSalesOrderLineItem.Opportunity_Line_Item_Id__c = item.Id;
                newSalesOrderLineItem.Sales_Order__c = salesOrder.Id;

                recordsToInsert.add(newSalesOrderLineItem);
            }
        }

        if (!recordsToInsert.isEmpty()) {
            insert recordsToInsert;
        }
    }


    public void afterUpdate(List<OpportunityLineItem> newOppLineItems, Map<Id, OpportunityLineItem> oldOppLineItems) {
        // todo
    }

    public void beforeDelete(List<OpportunityLineItem> oldOppLineItems) {

    }
}