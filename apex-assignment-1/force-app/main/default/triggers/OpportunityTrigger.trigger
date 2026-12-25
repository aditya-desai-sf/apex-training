trigger OpportunityTrigger on Opportunity (after insert, after update, before delete) {
    OpportunityTriggerHandler handler = new OpportunityTriggerHandler();

    switch on Trigger.operationType {
        when AFTER_INSERT {
            handler.afterInsert(Trigger.new);
        }
        when AFTER_UPDATE {
            handler.afterUpdate(Trigger.new, Trigger.oldMap);
        }
        when BEFORE_DELETE {
            handler.beforeDelete(Trigger.oldMap);
        }
    } 
}