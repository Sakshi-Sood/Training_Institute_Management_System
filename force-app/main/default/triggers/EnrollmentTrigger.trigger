/**
 * @description Bulkified before trigger on Enrollment__c delegating capacity and duplicate checks
 *              to EnrollmentTriggerHandler.
 */
trigger EnrollmentTrigger on Enrollment__c (before insert, before update) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            EnrollmentTriggerHandler.handleBeforeInsert(Trigger.new);
        } else if (Trigger.isUpdate) {
            EnrollmentTriggerHandler.handleBeforeUpdate(Trigger.new, Trigger.oldMap);
        }
    }
}
