// Executable SOSL Search across Students, Courses, and Trainers
// Run with: sf apex run --file scripts/apex/sosl_search.apex
String searchTerm = 'Cloud';
List<List<SObject>> results = [
    FIND :searchTerm IN ALL FIELDS
    RETURNING
        Student__c(Id, Name, Email__c, City__c, Status__c),
        Course__c(Id, Name, Course_Code__c, Category__c, Standard_Fee__c),
        Trainer__c(Id, Name, Email__c, Specialization__c)
];

List<Student__c> students = (List<Student__c>) results[0];
List<Course__c> courses = (List<Course__c>) results[1];
List<Trainer__c> trainers = (List<Trainer__c>) results[2];

System.debug('=== SOSL Search Results for "' + searchTerm + '" ===');
System.debug('Students matched: ' + students.size() + ' -> ' + students);
System.debug('Courses matched: ' + courses.size() + ' -> ' + courses);
System.debug('Trainers matched: ' + trainers.size() + ' -> ' + trainers);
