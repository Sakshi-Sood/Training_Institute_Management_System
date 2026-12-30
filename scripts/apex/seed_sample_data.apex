// Idempotent synthetic sample data seeder for SkillBridge Academy demos, reports, and dashboards.
// Run AFTER importing data/students_50.csv into Student__c.
// Execute with: sf apex run --file scripts/apex/seed_sample_data.apex

if ([SELECT COUNT() FROM Course__c] == 0) {
    List<Course__c> courses = new List<Course__c>{
        new Course__c(Name = 'Salesforce Admin & Flow Mastery', Course_Code__c = 'SF-ADM-101', Category__c = 'Salesforce', Duration_Weeks__c = 6, Standard_Fee__c = 18000, Description__c = 'Declarative automation, security, reports, and Lightning App Builder.', Is_Active__c = true),
        new Course__c(Name = 'Salesforce Platform Developer I', Course_Code__c = 'SF-PD1-201', Category__c = 'Salesforce', Duration_Weeks__c = 8, Standard_Fee__c = 25000, Description__c = 'Apex, triggers, SOQL, SOSL, LWC fundamentals, and testing.', Is_Active__c = true),
        new Course__c(Name = 'AWS Cloud Architect Essentials', Course_Code__c = 'CLD-AWS-101', Category__c = 'Cloud', Duration_Weeks__c = 8, Standard_Fee__c = 28000, Description__c = 'Cloud infrastructure, VPC, IAM, EC2, S3, and serverless patterns.', Is_Active__c = true),
        new Course__c(Name = 'Data Engineering & AI Foundations', Course_Code__c = 'DAI-ENG-101', Category__c = 'Data & AI', Duration_Weeks__c = 10, Standard_Fee__c = 32000, Description__c = 'SQL, ETL pipelines, Python analytics, and applied ML workflows.', Is_Active__c = true)
    };
    insert courses;

    List<Trainer__c> trainers = new List<Trainer__c>{
        new Trainer__c(Name = 'Ananya Rao', Email__c = 'ananya.rao@example.com', Phone__c = '+91-9000100001', Specialization__c = 'Salesforce', Experience_Years__c = 9, Is_Active__c = true),
        new Trainer__c(Name = 'Vikram Kulkarni', Email__c = 'vikram.kulkarni@example.com', Phone__c = '+91-9000100002', Specialization__c = 'Cloud', Experience_Years__c = 11, Is_Active__c = true),
        new Trainer__c(Name = 'Meera Nair', Email__c = 'meera.nair@example.com', Phone__c = '+91-9000100003', Specialization__c = 'Data & AI', Experience_Years__c = 7, Is_Active__c = true)
    };
    insert trainers;

    Map<String, Id> rtMap = new Map<String, Id>();
    for (RecordType rt : [SELECT Id, DeveloperName FROM RecordType WHERE SObjectType = 'Batch__c']) {
        rtMap.put(rt.DeveloperName, rt.Id);
    }

    List<Batch__c> batches = new List<Batch__c>{
        new Batch__c(
            Name = 'SF-ADM-Q1-Online',
            RecordTypeId = rtMap.get('Online'),
            Course__c = courses[0].Id,
            Trainer__c = trainers[0].Id,
            Start_Date__c = Date.today().addDays(5),
            End_Date__c = Date.today().addDays(47),
            Max_Capacity__c = 25,
            Delivery_Mode__c = 'Online',
            Platform__c = 'Zoom',
            Meeting_URL__c = 'https://example.com/zoom/sf-adm-q1',
            Recording_Enabled__c = true,
            Status__c = 'Open'
        ),
        new Batch__c(
            Name = 'SF-PD1-Q1-Classroom',
            RecordTypeId = rtMap.get('Classroom'),
            Course__c = courses[1].Id,
            Trainer__c = trainers[0].Id,
            Start_Date__c = Date.today().addDays(10),
            End_Date__c = Date.today().addDays(66),
            Max_Capacity__c = 20,
            Delivery_Mode__c = 'Classroom',
            Campus_Location__c = 'Bengaluru Central Campus',
            Room_Number__c = 'Lab-204',
            Seating_Capacity__c = 24,
            Status__c = 'Open'
        ),
        new Batch__c(
            Name = 'CLD-AWS-Q1-Online',
            RecordTypeId = rtMap.get('Online'),
            Course__c = courses[2].Id,
            Trainer__c = trainers[1].Id,
            Start_Date__c = Date.today().addDays(12),
            End_Date__c = Date.today().addDays(68),
            Max_Capacity__c = 20,
            Delivery_Mode__c = 'Online',
            Platform__c = 'Google Meet',
            Meeting_URL__c = 'https://example.com/meet/cld-aws-q1',
            Recording_Enabled__c = true,
            Status__c = 'Open'
        ),
        new Batch__c(
            Name = 'DAI-ENG-Q1-Classroom',
            RecordTypeId = rtMap.get('Classroom'),
            Course__c = courses[3].Id,
            Trainer__c = trainers[2].Id,
            Start_Date__c = Date.today().addDays(15),
            End_Date__c = Date.today().addDays(85),
            Max_Capacity__c = 15,
            Delivery_Mode__c = 'Classroom',
            Campus_Location__c = 'Hyderabad Tech Park',
            Room_Number__c = 'Room-302',
            Seating_Capacity__c = 18,
            Status__c = 'Open'
        )
    };
    insert batches;

    // Seed sample Enrollments & Payments using first 8 imported Students
    // (kept <= 8 per transaction to stay within emailSimple Developer Edition limits).
    List<Student__c> students = [SELECT Id FROM Student__c ORDER BY Name ASC LIMIT 8];
    if (students.size() >= 8) {
        List<Enrollment__c> enrs = new List<Enrollment__c>{
            new Enrollment__c(Student__c = students[0].Id, Batch__c = batches[0].Id, Status__c = 'Enrolled', Total_Fee__c = 18000, Amount_Paid__c = 18000, Due_Date__c = Date.today().addDays(10)),
            new Enrollment__c(Student__c = students[1].Id, Batch__c = batches[0].Id, Status__c = 'Enrolled', Total_Fee__c = 18000, Amount_Paid__c = 9000, Due_Date__c = Date.today().addDays(7)),
            new Enrollment__c(Student__c = students[2].Id, Batch__c = batches[1].Id, Status__c = 'Enrolled', Total_Fee__c = 25000, Amount_Paid__c = 15000, Due_Date__c = Date.today().addDays(5)),
            new Enrollment__c(Student__c = students[3].Id, Batch__c = batches[1].Id, Status__c = 'Completed', Total_Fee__c = 25000, Amount_Paid__c = 25000, Due_Date__c = Date.today().addDays(12)),
            new Enrollment__c(Student__c = students[4].Id, Batch__c = batches[2].Id, Status__c = 'Enrolled', Total_Fee__c = 28000, Amount_Paid__c = 10000, Due_Date__c = Date.today().addDays(4)),
            new Enrollment__c(Student__c = students[5].Id, Batch__c = batches[2].Id, Status__c = 'Enrolled', Total_Fee__c = 28000, Amount_Paid__c = 28000, Due_Date__c = Date.today().addDays(14)),
            new Enrollment__c(Student__c = students[6].Id, Batch__c = batches[3].Id, Status__c = 'Enrolled', Total_Fee__c = 32000, Amount_Paid__c = 12000, Due_Date__c = Date.today().addDays(6)),
            new Enrollment__c(Student__c = students[7].Id, Batch__c = batches[3].Id, Status__c = 'Dropped', Drop_Reason__c = 'Relocated to another city', Total_Fee__c = 32000, Amount_Paid__c = 0, Due_Date__c = Date.today().addDays(9))
        };
        insert enrs;

        List<Payment__c> payments = new List<Payment__c>{
            new Payment__c(Enrollment__c = enrs[0].Id, Amount__c = 18000, Payment_Date__c = Date.today(), Payment_Method__c = 'UPI', Status__c = 'Completed', Transaction_Ref__c = 'TXN-SB-1001'),
            new Payment__c(Enrollment__c = enrs[1].Id, Amount__c = 9000, Payment_Date__c = Date.today(), Payment_Method__c = 'Credit Card', Status__c = 'Completed', Transaction_Ref__c = 'TXN-SB-1002'),
            new Payment__c(Enrollment__c = enrs[2].Id, Amount__c = 15000, Payment_Date__c = Date.today(), Payment_Method__c = 'Bank Transfer', Status__c = 'Completed', Transaction_Ref__c = 'TXN-SB-1003'),
            new Payment__c(Enrollment__c = enrs[3].Id, Amount__c = 25000, Payment_Date__c = Date.today(), Payment_Method__c = 'UPI', Status__c = 'Completed', Transaction_Ref__c = 'TXN-SB-1004'),
            new Payment__c(Enrollment__c = enrs[4].Id, Amount__c = 10000, Payment_Date__c = Date.today(), Payment_Method__c = 'Debit Card', Status__c = 'Completed', Transaction_Ref__c = 'TXN-SB-1005'),
            new Payment__c(Enrollment__c = enrs[5].Id, Amount__c = 28000, Payment_Date__c = Date.today(), Payment_Method__c = 'Bank Transfer', Status__c = 'Completed', Transaction_Ref__c = 'TXN-SB-1006'),
            new Payment__c(Enrollment__c = enrs[6].Id, Amount__c = 12000, Payment_Date__c = Date.today(), Payment_Method__c = 'UPI', Status__c = 'Completed', Transaction_Ref__c = 'TXN-SB-1007')
        };
        insert payments;
    }
    System.debug('Seeded SkillBridge sample Courses, Trainers, Batches, Enrollments, and Payments.');
} else {
    System.debug('Sample Course__c records already exist; skipping seed.');
}
