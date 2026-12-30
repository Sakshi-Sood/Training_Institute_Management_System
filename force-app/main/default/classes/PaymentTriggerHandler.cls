/**
 * @description Recomputes Enrollment__c.Amount_Paid__c from Completed Payment__c records.
 *              Handles insert, update (including reparent/status change), delete, and undelete in bulk.
 */
public with sharing class PaymentTriggerHandler {
    private static final String STATUS_COMPLETED = 'Completed';

    public static void syncAmountPaid(Set<Id> enrollmentIds) {
        if (enrollmentIds == null || enrollmentIds.isEmpty()) {
            return;
        }

        Map<Id, Decimal> paidByEnrollment = new Map<Id, Decimal>();
        for (Id enrId : enrollmentIds) {
            paidByEnrollment.put(enrId, 0);
        }

        for (AggregateResult ar : [
            SELECT Enrollment__c enrId, SUM(Amount__c) totalPaid
            FROM Payment__c
            WHERE Enrollment__c IN :enrollmentIds
              AND Status__c = :STATUS_COMPLETED
            GROUP BY Enrollment__c
        ]) {
            Id enrId = (Id) ar.get('enrId');
            Decimal sumPaid = (Decimal) ar.get('totalPaid');
            paidByEnrollment.put(enrId, sumPaid == null ? 0 : sumPaid);
        }

        List<Enrollment__c> toUpdate = new List<Enrollment__c>();
        for (Enrollment__c enr : [
            SELECT Id, Amount_Paid__c
            FROM Enrollment__c
            WHERE Id IN :enrollmentIds
        ]) {
            Decimal expectedPaid = paidByEnrollment.get(enr.Id);
            if (enr.Amount_Paid__c != expectedPaid) {
                toUpdate.add(new Enrollment__c(Id = enr.Id, Amount_Paid__c = expectedPaid));
            }
        }

        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }
}
