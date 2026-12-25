public with sharing class OpportunityTriggerHandler {
    public void afterInsert(List<Opportunity> newOpps) {
        if (newOpps == null || newOpps.isEmpty()) {
            return;
        }

        List<Sales_Order__c> recordsToInsert = new List<Sales_Order__c>();

        for(Opportunity opp : newOpps) {
            Sales_Order__c newSalesOrder = new Sales_Order__c();
            newSalesOrder.Name = 'SO - ' + opp.Name;
            newSalesOrder.Opportunity__c = opp.Id;
            newSalesOrder.Stage__c = opp.StageName;
            newSalesOrder.Amount__c = opp.Amount;
            newSalesOrder.OwnerId = opp.OwnerId;
            recordsToInsert.add(newSalesOrder);
        }

        if (!recordsToInsert.isEmpty()) {
            insert recordsToInsert;
        }
    }

    public void afterUpdate(List<Opportunity> newOpps, Map<Id, Opportunity> oldOppMap) {
        Map<Id, Opportunity> changedOppsMap = new Map<Id, Opportunity>();

        for (Opportunity newOpp : newOpps) {
            Opportunity oldOpp = oldOppMap.get(newOpp.Id);
            
            if (newOpp.StageName != oldOpp.StageName || newOpp.Amount != oldOpp.Amount || newOpp.OwnerId != oldOpp.OwnerId || newOpp.Name != oldOpp.Name) {
                changedOppsMap.put(newOpp.Id, newOpp);
            }
        }

        if (changedOppsMap.isEmpty()) {
            return;
        }

        List<Sales_Order__c> relatedRecords = [
            SELECT Id, Opportunity__c, Stage__c, Amount__c, OwnerId
            FROM Sales_Order__c
            WHERE Opportunity__c IN :changedOppsMap.keySet()
        ];

        List<Sales_Order__c> recordsToUpdate = new List<Sales_Order__c>();
        for (Sales_Order__c child : relatedRecords) {
            Opportunity parentOpp = changedOppsMap.get(child.Opportunity__c);
            
            child.Name = 'SO - ' + parentOpp.Name;
            child.Stage__c = parentOpp.StageName;
            child.Amount__c = parentOpp.Amount;
            child.OwnerId = parentOpp.OwnerId;
            
            recordsToUpdate.add(child);
        }

        if (!recordsToUpdate.isEmpty()) {
            update recordsToUpdate;
        }
    }

    public void beforeDelete(Map<Id, Opportunity> oldOppMap) {
        if (oldOppMap == null || oldOppMap.isEmpty()) {
            return;
        }

        Map<Id, Sales_Order__c> soMap = new Map<Id, Sales_Order__c>([
            SELECT Id
            FROM Sales_Order__c
            WHERE Opportunity__c IN :oldOppMap.keySet()
        ]);

        if (soMap.isEmpty()) {
            return;
        }

        List<Sales_Order_Line__c> solRecordsToDelete = [
            SELECT Id
            FROM Sales_Order_Line__c
            WHERE Sales_Order__c IN :soMap.keySet()
        ];

        if (!solRecordsToDelete.isEmpty()) {
            delete solRecordsToDelete;
        }

        delete soMap.values();
    }
}