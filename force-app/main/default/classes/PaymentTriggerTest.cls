/**
 * @description Tests for PaymentTrigger & PaymentTriggerHandler verifying Amount_Paid__c
 *              stays synced across insert, status update, delete, undelete, and bulk ops.
 */
@IsTest
private class PaymentTriggerTest {
    @TestSetup
    static void setupData() {
        Course__c course = new Course__c(
            Name = 'Payment Sync Test Course',
            Course_Code__c = 'PAY-SYNC-101',
            Category__c = 'Salesforce',
            Duration_Weeks__c = 4,
            Standard_Fee__c = 20000,
            Is_Active__c = true
        );
        insert course;

        Batch__c batch = new Batch__c(
            Name = 'PAY-SYNC-BATCH',
            Course__c = course.Id,
            Start_Date__c = Date.today().addDays(5),
            End_Date__c = Date.today().addDays(35),
            Max_Capacity__c = 10,
            Delivery_Mode__c = 'Online',
            Status__c = 'Open'
        );
        insert batch;

        Student__c student = new Student__c(
            Name = 'Pay Sync Student',
            Email__c = 'paysync.student@example.com',
            Status__c = 'Active'
        );
        insert student;

        Enrollment__c enr = new Enrollment__c(
            Student__c = student.Id,
            Batch__c = batch.Id,
            Status__c = 'Enrolled',
            Total_Fee__c = 20000,
            Amount_Paid__c = 0,
            Due_Date__c = Date.today().addDays(10)
        );
        insert enr;
    }

    @IsTest
    static void testInsertUpdateDeleteUndeleteSync() {
        Enrollment__c enr = [SELECT Id, Amount_Paid__c, Balance_Due__c FROM Enrollment__c LIMIT 1];

        Test.startTest();
        Payment__c p1 = new Payment__c(
            Enrollment__c = enr.Id,
            Amount__c = 8000,
            Payment_Date__c = Date.today(),
            Payment_Method__c = 'UPI',
            Status__c = 'Completed',
            Transaction_Ref__c = 'TXN-TEST-1'
        );
        Payment__c p2 = new Payment__c(
            Enrollment__c = enr.Id,
            Amount__c = 5000,
            Payment_Date__c = Date.today(),
            Payment_Method__c = 'Credit Card',
            Status__c = 'Pending',
            Transaction_Ref__c = 'TXN-TEST-2'
        );
        insert new List<Payment__c>{ p1, p2 };

        enr = [SELECT Amount_Paid__c, Balance_Due__c FROM Enrollment__c WHERE Id = :enr.Id];
        Assert.areEqual(8000, enr.Amount_Paid__c, 'Only Completed payment should count toward Amount_Paid__c.');
        Assert.areEqual(12000, enr.Balance_Due__c, 'Balance due should update to 12000.');

        // Promote p2 to Completed
        p2.Status__c = 'Completed';
        update p2;
        enr = [SELECT Amount_Paid__c, Balance_Due__c FROM Enrollment__c WHERE Id = :enr.Id];
        Assert.areEqual(13000, enr.Amount_Paid__c, 'Both Completed payments should sum to 13000.');

        // Delete p1
        delete p1;
        enr = [SELECT Amount_Paid__c FROM Enrollment__c WHERE Id = :enr.Id];
        Assert.areEqual(5000, enr.Amount_Paid__c, 'Deleting p1 should reduce Amount_Paid__c to 5000.');

        // Undelete p1
        undelete p1;
        enr = [SELECT Amount_Paid__c FROM Enrollment__c WHERE Id = :enr.Id];
        Assert.areEqual(13000, enr.Amount_Paid__c, 'Undeleting p1 should restore Amount_Paid__c to 13000.');
        Test.stopTest();
    }
}
