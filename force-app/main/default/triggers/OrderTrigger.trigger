trigger OrderTrigger on Order__c (after update) {
    if (Trigger.isAfter && Trigger.isUpdate) {
        OrderTriggerHandler.handleShipped(Trigger.new, Trigger.oldMap);
    }
}