/**
 * @description Verifies role-based access: a Counselor can enroll and record payments for students
 *              and batches they do not own; a Trainer can see rosters but no fee fields.
 */
@IsTest
private class SecurityAccessTest {
    private static User createUser(String alias, String roleName, String permissionName, Boolean isGroup) {
        User u = new User(
            Alias = alias,
            Email = alias + '@example.com',
            Username = alias + '.' + System.currentTimeMillis() + '@example.com',
            LastName = alias,
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard Platform User'].Id,
            UserRoleId = [SELECT Id FROM UserRole WHERE DeveloperName = :roleName].Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            LanguageLocaleKey = 'en_US',
            EmailEncodingKey = 'UTF-8'
        );
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert u;
            PermissionSetAssignment psa = new PermissionSetAssignment(AssigneeId = u.Id);
            if (isGroup) {
                psa.PermissionSetGroupId = [SELECT Id FROM PermissionSetGroup WHERE DeveloperName = :permissionName].Id;
                Test.calculatePermissionSetGroup(psa.PermissionSetGroupId);
            } else {
                psa.PermissionSetId = [SELECT Id FROM PermissionSet WHERE Name = :permissionName].Id;
            }
            insert psa;
        }
        return u;
    }

    private static Map<String, Id> createRecordsOwnedByAdmin() {
        Course__c course = new Course__c(Name = 'Access Course', Course_Code__c = 'ACC-101', Standard_Fee__c = 10000);
        insert course;
        Batch__c batch = new Batch__c(
            Name = 'ACC-BATCH', Course__c = course.Id, Delivery_Mode__c = 'Online', Status__c = 'Open',
            Start_Date__c = Date.today().addDays(5), End_Date__c = Date.today().addDays(35), Max_Capacity__c = 5
        );
        insert batch;
        Student__c student = new Student__c(Name = 'Access Student', Email__c = 'access.student@example.com');
        insert student;
        return new Map<String, Id>{ 'batch' => batch.Id, 'student' => student.Id };
    }

    @IsTest
    static void counselorCanEnrollAndRecordPayment() {
        User counselor = createUser('couns', 'SkillBridge_Counselor', 'SkillBridge_Counselor_Group', true);
        Map<String, Id> ids;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            ids = createRecordsOwnedByAdmin();
        }

        System.runAs(counselor) {
            Test.startTest();
            Enrollment__c enr = new Enrollment__c(
                Student__c = ids.get('student'), Batch__c = ids.get('batch'),
                Status__c = 'Enrolled', Total_Fee__c = 10000, Amount_Paid__c = 0
            );
            insert as user enr;
            insert as user new Payment__c(
                Enrollment__c = enr.Id, Amount__c = 4000, Payment_Date__c = Date.today(),
                Payment_Method__c = 'UPI', Status__c = 'Completed', Transaction_Ref__c = 'TXN-ACC-1'
            );
            Test.stopTest();
            Assert.areEqual(4000, [SELECT Amount_Paid__c FROM Enrollment__c WHERE Id = :enr.Id].Amount_Paid__c);
        }
    }

    @IsTest
    static void trainerSeesRosterWithoutFees() {
        User trainer = createUser('train', 'SkillBridge_Trainer', 'SkillBridge_Trainer_Access', false);
        System.runAs(new User(Id = UserInfo.getUserId())) {
            Map<String, Id> ids = createRecordsOwnedByAdmin();
            insert new Enrollment__c(
                Student__c = ids.get('student'), Batch__c = ids.get('batch'),
                Status__c = 'Enrolled', Total_Fee__c = 10000
            );
        }

        System.runAs(trainer) {
            Assert.areEqual(1, [SELECT COUNT() FROM Enrollment__c WHERE Batch__r.Name = 'ACC-BATCH' WITH USER_MODE]);
            Assert.areEqual(1, [SELECT COUNT() FROM Student__c WHERE Name = 'Access Student' WITH USER_MODE]);
            Assert.isFalse(Schema.SObjectType.Enrollment__c.fields.Total_Fee__c.isAccessible());
            Assert.isFalse(Schema.SObjectType.Enrollment__c.fields.Balance_Due__c.isAccessible());
            Assert.isFalse(Schema.SObjectType.Course__c.fields.Standard_Fee__c.isAccessible());
            Assert.isFalse(Schema.SObjectType.Payment__c.isAccessible());
        }
    }
}
