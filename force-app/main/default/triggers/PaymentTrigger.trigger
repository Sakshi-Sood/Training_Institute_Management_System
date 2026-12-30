/**
 * @description Bulkified after trigger on Payment__c keeping Enrollment__c.Amount_Paid__c
 *              synchronized with the sum of Completed Payment__c records.
 */
trigger PaymentTrigger on Payment__c (after insert, after update, after delete, after undelete) {
    Set<Id> enrollmentIds = new Set<Id>();

    if (Trigger.new != null) {
        for (Payment__c p : Trigger.new) {
            if (p.Enrollment__c != null) {
                enrollmentIds.add(p.Enrollment__c);
            }
        }
    }
    if (Trigger.old != null) {
        for (Payment__c p : Trigger.old) {
            if (p.Enrollment__c != null) {
                enrollmentIds.add(p.Enrollment__c);
            }
        }
    }

    if (!enrollmentIds.isEmpty()) {
        PaymentTriggerHandler.syncAmountPaid(enrollmentIds);
    }
}
