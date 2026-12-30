/**
 * @description Unit tests for EnrollmentTrigger and EnrollmentTriggerHandler covering:
 *              positive inserts, capacity enforcement, existing & in-batch duplicates,
 *              bulk partial-success inserts, and update transitions.
 */
@IsTest
private class EnrollmentTriggerTest {
    @TestSetup
    static void setupData() {
        Course__c course = new Course__c(
            Name = 'Salesforce Platform Developer',
            Course_Code__c = 'SF-PD1-TEST',
            Category__c = 'Salesforce',
            Duration_Weeks__c = 8,
            Standard_Fee__c = 25000,
            Is_Active__c = true
        );
        insert course;

        Trainer__c trainer = new Trainer__c(
            Name = 'Test Trainer',
            Email__c = 'trainer.test@example.com',
            Specialization__c = 'Salesforce',
            Experience_Years__c = 6,
            Is_Active__c = true
        );
        insert trainer;

        Batch__c smallBatch = new Batch__c(
            Name = 'Batch Alpha - Small',
            Course__c = course.Id,
            Trainer__c = trainer.Id,
            Start_Date__c = Date.today().addDays(7),
            End_Date__c = Date.today().addDays(63),
            Max_Capacity__c = 2,
            Delivery_Mode__c = 'Online',
            Status__c = 'Open'
        );
        Batch__c bulkBatch = new Batch__c(
            Name = 'Batch Beta - Bulk',
            Course__c = course.Id,
            Trainer__c = trainer.Id,
            Start_Date__c = Date.today().addDays(14),
            End_Date__c = Date.today().addDays(70),
            Max_Capacity__c = 25,
            Delivery_Mode__c = 'Classroom',
            Status__c = 'Open'
        );
        insert new List<Batch__c>{ smallBatch, bulkBatch };

        List<Student__c> students = new List<Student__c>();
        for (Integer i = 1; i <= 30; i++) {
            students.add(new Student__c(
                Name = 'Student ' + i,
                Email__c = 'student' + i + '@example.com',
                City__c = 'Bengaluru',
                Status__c = 'Active'
            ));
        }
        insert students;
    }

    private static List<Student__c> getStudents() {
        return [SELECT Id, Name FROM Student__c ORDER BY Name ASC];
    }

    private static Batch__c getBatch(String name) {
        return [SELECT Id, Max_Capacity__c, Total_Enrolled__c FROM Batch__c WHERE Name = :name LIMIT 1];
    }

    @IsTest
    static void testPositiveEnrollmentAndRollup() {
        List<Student__c> students = getStudents();
        Batch__c batch = getBatch('Batch Alpha - Small');

        Test.startTest();
        Enrollment__c enr = new Enrollment__c(
            Student__c = students[0].Id,
            Batch__c = batch.Id,
            Status__c = 'Enrolled',
            Total_Fee__c = 25000,
            Amount_Paid__c = 10000,
            Due_Date__c = Date.today().addDays(15)
        );
        insert enr;
        Test.stopTest();

        Batch__c refreshed = [SELECT Total_Enrolled__c, Available_Seats__c, Batch_Duration__c FROM Batch__c WHERE Id = :batch.Id];
        Enrollment__c saved = [SELECT Balance_Due__c, Course_Name__c FROM Enrollment__c WHERE Id = :enr.Id];

        Assert.areEqual(1, refreshed.Total_Enrolled__c, 'Roll-up should count 1 active enrollment.');
        Assert.areEqual(1, refreshed.Available_Seats__c, 'Available seats should be 1.');
        Assert.areEqual(56, refreshed.Batch_Duration__c, 'Duration formula should equal 56 days.');
        Assert.areEqual(15000, saved.Balance_Due__c, 'Balance due formula should equal 15000.');
        Assert.areEqual('Salesforce Platform Developer', saved.Course_Name__c, 'Cross-object course formula should match.');
    }

    @IsTest
    static void testBlockWhenBatchIsFull() {
        List<Student__c> students = getStudents();
        Batch__c batch = getBatch('Batch Alpha - Small');

        insert new List<Enrollment__c>{
            new Enrollment__c(Student__c = students[0].Id, Batch__c = batch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000),
            new Enrollment__c(Student__c = students[1].Id, Batch__c = batch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000)
        };

        Test.startTest();
        Database.SaveResult sr = Database.insert(
            new Enrollment__c(Student__c = students[2].Id, Batch__c = batch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000),
            false
        );
        Test.stopTest();

        Assert.isFalse(sr.isSuccess(), 'Third enrollment in capacity-2 batch must be blocked.');
        Assert.isTrue(sr.getErrors()[0].getMessage().contains('full'), 'Error message should mention full batch.');
    }

    @IsTest
    static void testBlockDuplicateAgainstExisting() {
        List<Student__c> students = getStudents();
        Batch__c batch = getBatch('Batch Beta - Bulk');

        insert new Enrollment__c(Student__c = students[0].Id, Batch__c = batch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000);

        Test.startTest();
        Database.SaveResult sr = Database.insert(
            new Enrollment__c(Student__c = students[0].Id, Batch__c = batch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000),
            false
        );
        Test.stopTest();

        Assert.isFalse(sr.isSuccess(), 'Duplicate student+batch enrollment must fail.');
        Assert.isTrue(sr.getErrors()[0].getMessage().contains('Duplicate'), 'Error message should indicate duplicate enrollment.');
    }

    @IsTest
    static void testBlockDuplicatesWithinBulkInsertAndOverflow() {
        List<Student__c> students = getStudents();
        Batch__c batch = getBatch('Batch Alpha - Small');

        // 1 valid, 1 duplicate of #0, 1 valid (#1 filling capacity 2), 1 overflow (#2)
        List<Enrollment__c> incoming = new List<Enrollment__c>{
            new Enrollment__c(Student__c = students[0].Id, Batch__c = batch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000),
            new Enrollment__c(Student__c = students[0].Id, Batch__c = batch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000),
            new Enrollment__c(Student__c = students[1].Id, Batch__c = batch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000),
            new Enrollment__c(Student__c = students[2].Id, Batch__c = batch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000)
        };

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(incoming, false);
        Test.stopTest();

        Assert.isTrue(results[0].isSuccess(), 'First record should succeed.');
        Assert.isFalse(results[1].isSuccess(), 'In-batch duplicate should fail.');
        Assert.isTrue(results[2].isSuccess(), 'Second unique record should fill capacity.');
        Assert.isFalse(results[3].isSuccess(), 'Third unique record should exceed capacity and fail.');
    }

    @IsTest
    static void testBulkInsert25ValidEnrollments() {
        List<Student__c> students = getStudents();
        Batch__c batch = getBatch('Batch Beta - Bulk');

        List<Enrollment__c> incoming = new List<Enrollment__c>();
        for (Integer i = 0; i < 25; i++) {
            incoming.add(new Enrollment__c(
                Student__c = students[i].Id,
                Batch__c = batch.Id,
                Status__c = 'Enrolled',
                Total_Fee__c = 25000
            ));
        }

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(incoming, false);
        Test.stopTest();

        Integer successCount = 0;
        for (Database.SaveResult sr : results) {
            if (sr.isSuccess()) {
                successCount++;
            }
        }
        Assert.areEqual(25, successCount, 'All 25 bulk enrollments should succeed within capacity.');
        Assert.areEqual(25, [SELECT Total_Enrolled__c FROM Batch__c WHERE Id = :batch.Id].Total_Enrolled__c);
    }

    @IsTest
    static void testUpdateReactivationAndDuplicateBlock() {
        List<Student__c> students = getStudents();
        Batch__c smallBatch = getBatch('Batch Alpha - Small');
        Batch__c bulkBatch = getBatch('Batch Beta - Bulk');

        Enrollment__c e1 = new Enrollment__c(Student__c = students[0].Id, Batch__c = smallBatch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000);
        Enrollment__c e2 = new Enrollment__c(Student__c = students[1].Id, Batch__c = smallBatch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000);
        Enrollment__c eDroppedNew = new Enrollment__c(Student__c = students[3].Id, Batch__c = bulkBatch.Id, Status__c = 'Dropped', Drop_Reason__c = 'Deferred start', Total_Fee__c = 25000);
        insert new List<Enrollment__c>{ e1, e2, eDroppedNew };

        Test.startTest();
        // Updating unrelated field on full batch should still succeed.
        e1.Amount_Paid__c = 5000;
        Database.SaveResult validUpdate = Database.update(e1, false);
        Assert.isTrue(validUpdate.isSuccess(), 'Updating fee on existing enrollment in full batch should succeed.');

        // Dropping e2 frees a seat in smallBatch.
        e2.Status__c = 'Dropped';
        e2.Drop_Reason__c = 'Schedule conflict';
        update e2;

        // Inserting a new enrollment e3 into smallBatch fills it back to 2/2.
        Enrollment__c e3 = new Enrollment__c(Student__c = students[2].Id, Batch__c = smallBatch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000);
        insert e3;

        // Reactivating dropped e2 when smallBatch is full again (e1 + e3) must be blocked.
        e2.Status__c = 'Enrolled';
        Database.SaveResult blockedReactivate = Database.update(e2, false);
        Assert.isFalse(blockedReactivate.isSuccess(), 'Reactivating dropped enrollment into full batch must be blocked.');

        // Inserting a second active enrollment for student 3 into bulkBatch, then trying to reactivate eDroppedNew must hit duplicate block.
        insert new Enrollment__c(Student__c = students[3].Id, Batch__c = bulkBatch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000);
        eDroppedNew.Status__c = 'Enrolled';
        Database.SaveResult blockedReactivateDup = Database.update(eDroppedNew, false);
        Assert.isFalse(blockedReactivateDup.isSuccess(), 'Reactivating dropped enrollment when active duplicate exists must be blocked.');
        Test.stopTest();
    }

    @IsTest
    static void testValidationRules() {
        List<Student__c> students = getStudents();
        Batch__c batch = getBatch('Batch Beta - Bulk');
        Course__c course = [SELECT Id FROM Course__c LIMIT 1];

        Test.startTest();
        Database.SaveResult badBatch = Database.insert(new Batch__c(
            Name = 'Invalid Dates Batch',
            Course__c = course.Id,
            Start_Date__c = Date.today().addDays(10),
            End_Date__c = Date.today().addDays(10),
            Max_Capacity__c = 10,
            Delivery_Mode__c = 'Online'
        ), false);

        Enrollment__c enr = new Enrollment__c(Student__c = students[5].Id, Batch__c = batch.Id, Status__c = 'Enrolled', Total_Fee__c = 25000);
        insert enr;
        enr.Status__c = 'Dropped';
        Database.SaveResult badDrop = Database.update(enr, false);
        Test.stopTest();

        Assert.isFalse(badBatch.isSuccess(), 'Batch with End Date equal to Start Date must fail validation rule.');
        Assert.isFalse(badDrop.isSuccess(), 'Dropping enrollment without Drop Reason must fail validation rule.');
    }
}
