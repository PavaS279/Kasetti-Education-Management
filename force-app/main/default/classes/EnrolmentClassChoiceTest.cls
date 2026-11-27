@IsTest
private class EnrolmentClassChoiceTest {
  @IsTest
  static void aLearnerSeesOnlyTheClassesOfTheirApprovedApplication() {
    System.runAs(TestDataFactory.admin()) {
      TestDataFactory.createReferenceData();
      Branch__c branch = TestDataFactory.createBranch();
      LearningCourse maths = TestDataFactory.createCourse('Maths Choice');
      LearningCourse science = TestDataFactory.createCourse('Science Choice');
      CourseOffering mathsClass = TestDataFactory.createOffering(
        maths.Id,
        branch.Id,
        10
      );
      TestDataFactory.createOffering(science.Id, branch.Id, 10);
      Account learner = PersonAccountService.buildPerson(
        'Ria',
        TestDataFactory.uniqueName('Learner'),
        null,
        null,
        branch.Id,
        'Learner'
      );
      insert learner;
      learner = [
        SELECT Id, PersonContactId
        FROM Account
        WHERE Id = :learner.Id
      ];

      EnrolmentController.ClassChoice none = EnrolmentController.getClassesForLearner(
        learner.Id,
        null,
        branch.Id,
        null
      );
      Assert.areEqual('classes', none.mode);
      Assert.isTrue(none.classes.isEmpty(), 'No approved application yet');
      Assert.isTrue(
        none.message.contains('no approved application'),
        none.message
      );

      IndividualApplication application = new IndividualApplication(
        Category = 'Education',
        AccountId = learner.Id,
        ContactId = learner.PersonContactId,
        Status = 'Processing',
        Branch__c = branch.Id,
        Learning_Course__c = maths.Id
      );
      insert application;
      Database.update(
        new IndividualApplication(
          Id = application.Id,
          Offer_Status__c = 'Offered',
          Offer_Expiry_Date__c = Date.today().addDays(14)
        ),
        AccessLevel.SYSTEM_MODE
      );
      EnrolmentController.ClassChoice approved = EnrolmentController.getClassesForLearner(
        learner.Id,
        null,
        branch.Id,
        null
      );
      Assert.areEqual(1, approved.classes.size(), 'Only the Maths class');
      Assert.areEqual(mathsClass.Id, approved.classes[0].Id);

      // From an application: that application's course, as before.
      EnrolmentController.ClassChoice fromApplication = EnrolmentController.getClassesForLearner(
        learner.Id,
        science.Id,
        branch.Id,
        application.Id
      );
      Assert.areEqual(1, fromApplication.classes.size());
      Assert.areNotEqual(mathsClass.Id, fromApplication.classes[0].Id);
    }
  }

  @IsTest
  static void aCollegeStudentIsOfferedOnlyTheirProgrammeSections() {
    CollegeTestFactory.Fixture f = CollegeTestFactory.create(5, 7);
    Programme_Enrolment__c pe = new Programme_Enrolment__c(
      Student__c = f.admission.AccountId,
      Programme__c = f.programme.Id,
      Branch__c = f.branch.Id,
      Campus__c = f.campus.Id,
      Campus_Branch__c = f.intake.Id,
      Application__c = f.admission.Id,
      Entry_Route__c = 'Regular',
      Entry_Year_Of_Study__c = 1,
      Admission_Year__c = 2026,
      Academic_Year__c = '2026-27',
      Current_Year_Of_Study__c = 1,
      Status__c = 'Provisional',
      Payment_Due_By__c = Date.today().addDays(7)
    );
    insert pe;
    System.runAs(f.dean) {
      EnrolmentController.ClassChoice pending = EnrolmentController.getClassesForLearner(
        f.admission.AccountId,
        null,
        f.campus.Id,
        null
      );
      Assert.areEqual('college', pending.mode);
      Assert.areEqual(pe.Id, pending.programmeEnrolmentId);
      Assert.isTrue(
        pending.message.contains('fee is not yet received'),
        pending.message
      );
      Assert.isTrue(pending.classes.isEmpty());
    }
    pe.Status__c = 'Enrolled';
    pe.Roll_Number__c = 'KT26AAAD777';
    update pe;
    System.runAs(f.dean) {
      EnrolmentController.ClassChoice enrolled = EnrolmentController.getClassesForLearner(
        f.admission.AccountId,
        null,
        f.campus.Id,
        null
      );
      Assert.areEqual('college', enrolled.mode);
      // No learning-centre classes: only programme sections (none opened in this test).
      Assert.isTrue(enrolled.classes.isEmpty());
      Assert.isTrue(
        enrolled.message.contains('No section is open'),
        enrolled.message
      );
    }
  }

  @IsTest
  static void aLearnerIsRequired() {
    try {
      EnrolmentController.getClassesForLearner(null, null, null, null);
      Assert.fail('Learner required');
    } catch (AuraHandledException e) {
      Assert.isTrue(true);
    }
  }
}
