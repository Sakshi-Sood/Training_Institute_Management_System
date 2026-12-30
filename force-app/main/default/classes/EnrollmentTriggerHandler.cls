/**
 * @description Bulkified handler enforcing Enrollment__c business invariants:
 *              1. Prevent duplicate active enrollments for the same Student__c + Batch__c
 *                 (both within the incoming trigger batch and against existing records).
 *              2. Block enrollment when target Batch__c has reached Max_Capacity__c,
 *                 accounting for existing Total_Enrolled__c plus incoming records in the batch.
 */
public with sharing class EnrollmentTriggerHandler {
    private static final String STATUS_DROPPED = 'Dropped';

    public static void handleBeforeInsert(List<Enrollment__c> newList) {
        validateEnrollments(newList, null);
    }

    public static void handleBeforeUpdate(List<Enrollment__c> newList, Map<Id, Enrollment__c> oldMap) {
        validateEnrollments(newList, oldMap);
    }

    private static void validateEnrollments(List<Enrollment__c> newList, Map<Id, Enrollment__c> oldMap) {
        if (newList == null || newList.isEmpty()) {
            return;
        }

        Boolean isUpdate = (oldMap != null);
        Set<Id> studentIds = new Set<Id>();
        Set<Id> batchIds = new Set<Id>();
        List<Enrollment__c> seatCandidates = new List<Enrollment__c>();

        for (Enrollment__c rec : newList) {
            if (rec.Student__c == null || rec.Batch__c == null) {
                continue;
            }
            if (rec.Status__c == STATUS_DROPPED) {
                continue;
            }

            if (!isUpdate) {
                studentIds.add(rec.Student__c);
                batchIds.add(rec.Batch__c);
                seatCandidates.add(rec);
            } else {
                Enrollment__c oldRec = oldMap.get(rec.Id);
                Boolean pairChanged = (rec.Student__c != oldRec.Student__c || rec.Batch__c != oldRec.Batch__c);
                Boolean reactivated = (oldRec.Status__c == STATUS_DROPPED && rec.Status__c != STATUS_DROPPED);
                Boolean movedToBatch = (rec.Batch__c != oldRec.Batch__c);

                if (pairChanged || reactivated) {
                    studentIds.add(rec.Student__c);
                    batchIds.add(rec.Batch__c);
                }
                if (movedToBatch || reactivated) {
                    seatCandidates.add(rec);
                }
            }
        }

        if (batchIds.isEmpty()) {
            return;
        }

        // Lock the Batch rows before reading anything, so concurrent transactions enrolling into the
        // same batch run one at a time and cannot both take the last seat or create the same pair.
        // Total_Enrolled__c excludes Dropped.
        Map<Id, Batch__c> batchMap = new Map<Id, Batch__c>([
            SELECT Id, Name, Max_Capacity__c, Total_Enrolled__c
            FROM Batch__c
            WHERE Id IN :batchIds
            FOR UPDATE
        ]);

        // Track existing non-dropped Student+Batch pairs to detect duplicates.
        Set<String> existingPairs = new Set<String>();
        Set<Id> currentRecordIds = isUpdate ? oldMap.keySet() : new Set<Id>();

        if (!studentIds.isEmpty()) {
            for (Enrollment__c existing : [
                SELECT Id, Student__c, Batch__c
                FROM Enrollment__c
                WHERE Student__c IN :studentIds
                  AND Batch__c IN :batchIds
                  AND Status__c != :STATUS_DROPPED
                  AND Id NOT IN :currentRecordIds
            ]) {
                existingPairs.add(buildPairKey(existing.Student__c, existing.Batch__c));
            }
        }

        // Pre-seed seen pairs with already-active unchanged records in the same update batch.
        Set<String> seenPairs = new Set<String>();
        if (isUpdate) {
            for (Enrollment__c rec : newList) {
                if (rec.Student__c == null || rec.Batch__c == null || rec.Status__c == STATUS_DROPPED) {
                    continue;
                }
                Enrollment__c oldRec = oldMap.get(rec.Id);
                Boolean pairChanged = (rec.Student__c != oldRec.Student__c || rec.Batch__c != oldRec.Batch__c);
                Boolean reactivated = (oldRec.Status__c == STATUS_DROPPED && rec.Status__c != STATUS_DROPPED);
                if (!pairChanged && !reactivated) {
                    seenPairs.add(buildPairKey(rec.Student__c, rec.Batch__c));
                }
            }
        }

        // Track seats consumed by accepted incoming records within this DML execution.
        Map<Id, Integer> incomingSeatsByBatch = new Map<Id, Integer>();
        Set<Enrollment__c> seatCandidateSet = new Set<Enrollment__c>(seatCandidates);

        for (Enrollment__c rec : newList) {
            if (rec.Student__c == null || rec.Batch__c == null || rec.Status__c == STATUS_DROPPED) {
                continue;
            }

            Boolean needsDupCheck = !isUpdate;
            if (isUpdate) {
                Enrollment__c oldRec = oldMap.get(rec.Id);
                needsDupCheck = (
                    rec.Student__c != oldRec.Student__c ||
                    rec.Batch__c != oldRec.Batch__c ||
                    (oldRec.Status__c == STATUS_DROPPED && rec.Status__c != STATUS_DROPPED)
                );
            }

            String pairKey = buildPairKey(rec.Student__c, rec.Batch__c);
            if (needsDupCheck && (existingPairs.contains(pairKey) || seenPairs.contains(pairKey))) {
                rec.addError('Duplicate enrollment detected: this student is already actively enrolled in the selected batch.');
                continue;
            }

            if (seatCandidateSet.contains(rec)) {
                Batch__c batch = batchMap.get(rec.Batch__c);
                if (batch != null && batch.Max_Capacity__c != null) {
                    Decimal currentEnrolled = (batch.Total_Enrolled__c == null) ? 0 : batch.Total_Enrolled__c;
                    Integer incomingSoFar = incomingSeatsByBatch.containsKey(batch.Id)
                        ? incomingSeatsByBatch.get(batch.Id)
                        : 0;

                    if (currentEnrolled + incomingSoFar + 1 > batch.Max_Capacity__c) {
                        rec.addError(
                            'Cannot enroll student: Batch "' + batch.Name + '" is full (capacity: ' +
                            String.valueOf(batch.Max_Capacity__c.intValue()) + ').'
                        );
                        continue;
                    }
                    incomingSeatsByBatch.put(batch.Id, incomingSoFar + 1);
                }
            }

            if (needsDupCheck) {
                seenPairs.add(pairKey);
            }
        }
    }

    private static String buildPairKey(Id studentId, Id batchId) {
        return String.valueOf(studentId) + '|' + String.valueOf(batchId);
    }
}
