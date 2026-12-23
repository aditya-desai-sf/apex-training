public with sharing class OpportunityTriggerHandler {
    public OpportunityTriggerHandler() {

    }

    public void afterInsert(List<Opportunity> newOpps) {
        if (newOpps == null || newOpps.isEmpty()) {
            return;
        }

        List<Sales_Order__c> recordsToInsert = new List<Sales_Order__c>();

        for(Opportunity opp : newOpps) {
            Sales_Order__c newSalesOrder = new Sales_Order__c();
            newSalesOrder.Opportunity__c = opp.Id;
            newSalesOrder.Stage__c = 'New';
            newSalesOrder.Amount__c = opp.Amount;
            newSalesOrder.OwnerId = opp.OwnerId;
            recordsToInsert.add(newSalesOrder);
        }

        if (!recordsToInsert.isEmpty()) {
            insert recordsToInsert;
        }
    }

    public void afterUpdate(List<Opportunity> newOpps, List<Opportunity> oldOpps) {
        // Implement logic for after update
    }

    public void beforeDelete(List<Opportunity> oldOpps) {

    }
}