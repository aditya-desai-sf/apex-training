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
                newSalesOrderLineItem.Quantity__c = item.Quantity;
                newSalesOrderLineItem.Unit_Price__c = item.UnitPrice;
                newSalesOrderLineItem.Total_Price__c = item.TotalPrice;
                recordsToInsert.add(newSalesOrderLineItem);
            }
        }

        if (!recordsToInsert.isEmpty()) {
            try {
                insert recordsToInsert;
            } catch (DmlException e) {
                System.debug(e.getMessage());
            }
        }
    }


    public void afterUpdate(List<OpportunityLineItem> newOppLineItems, Map<Id, OpportunityLineItem> oldOppLineItemsMap) {
        if(newOppLineItems == null || newOppLineItems.isEmpty() || oldOppLineItemsMap == null || oldOppLineItemsMap.isEmpty()) {
            return;
        }

        Map<Id,OpportunityLineItem> changedOppLineItems = new Map<Id,OpportunityLineItem>();
        for(OpportunityLineItem newItem : newOppLineItems) {
            OpportunityLineItem oldOppLineItem = oldOppLineItemsMap.get(newItem.Id);

            if(newItem.Quantity != oldOppLineItem.Quantity || newItem.UnitPrice != oldOppLineItem.UnitPrice) {
                changedOppLineItems.put(newItem.Id, newItem);
            }
        }

        if(changedOppLineItems.isEmpty()) {
            return;
        }

        List<Sales_Order_Line__c> relatedRecords = [
            SELECT Id, Opportunity_Line_Item_Id__c
            FROM Sales_Order_Line__c
            WHERE Opportunity_Line_Item_Id__c IN :changedOppLineItems.keySet()
        ];

        List<Sales_Order_Line__c> recordsToUpdate = new List<Sales_Order_Line__c>();
        for(Sales_Order_Line__c item : relatedRecords) {
            OpportunityLineItem oppLineItem = changedOppLineItems.get(item.Opportunity_Line_Item_Id__c);
            
            item.Quantity__c = oppLineItem.Quantity;
            item.Unit_Price__c = oppLineItem.UnitPrice;
            item.Total_Price__c = oppLineItem.TotalPrice;
            recordsToUpdate.add(item);
        }

        if(!recordsToUpdate.isEmpty()) {
            try {
                update recordsToUpdate;
            } catch (DmlException e) {
                System.debug(e.getMessage());
            }
        }
    }

    public void afterDelete(Map<Id, OpportunityLineItem> oldOppLineItemMap) {
        if (oldOppLineItemMap == null || oldOppLineItemMap.isEmpty()) {
            return;
        }

        List<Sales_Order_Line__c> recordsToDelete = [
            SELECT Id
            FROM Sales_Order_Line__c
            WHERE Opportunity_Line_Item_Id__c IN :oldOppLineItemMap.keySet()
        ];

        if(!recordsToDelete.isEmpty()) {
            try {
                delete recordsToDelete;
            } catch(DmlException e) {
                System.debug(e.getMessage());
            }
        }
    }
}