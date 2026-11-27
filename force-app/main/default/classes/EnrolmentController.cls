/** Lightning controller for the enrolment wizard and class roster. */
public with sharing class EnrolmentController {
  public class RosterRow {
    @AuraEnabled
    public Id enrolmentId;
    @AuraEnabled
    public Id learnerAccountId;
    @AuraEnabled
    public String learnerName;
    @AuraEnabled
    public String status;
    @AuraEnabled
    public Date startDate;
    @AuraEnabled
    public Decimal agreedTotal;
    @AuraEnabled
    public String discountCode;
    @AuraEnabled
    public String discountApproval;
    @AuraEnabled
    public String billingStatus;
  }

  public class Roster {
    @AuraEnabled
    public CourseOffering offering;
    @AuraEnabled
    public List<RosterRow> rows = new List<RosterRow>();
    @AuraEnabled
    public Integer seatsTaken;
    @AuraEnabled
    public Boolean canApproveDiscounts;
    @AuraEnabled
    public Boolean canManageBilling;
  }

  @AuraEnabled(cacheable=true)
  public static Roster getRoster(Id offeringId) {
    try {
      Roster roster = new Roster();
      List<CourseOffering> offerings = [
        SELECT
          Id,
          Name,
          LearningCourseId,
          LearningCourse.Name,
          Branch__c,
          Branch__r.Name,
          Room__r.Name,
          Delivery_Mode__c,
          Class_Status__c,
          EnrollmentCapacity,
          Seats_Taken__c,
          Seats_Available__c,
          StartDate,
          EndDate,
          PrimaryFaculty.Name,
          Teacher_User__r.Name
        FROM CourseOffering
        WHERE Id = :offeringId
        WITH USER_MODE
      ];
      if (offerings.isEmpty()) {
        throw new AppException('Class not found or not accessible.');
      }
      roster.offering = offerings[0];
      roster.canApproveDiscounts = FeatureManagement.checkPermission(
        EnrolmentService.APPROVE_PERMISSION
      );
      roster.canManageBilling = FeatureManagement.checkPermission(
        BillingService.MANAGE_PERMISSION
      );
      Integer taken = 0;
      for (CourseOfferingParticipant p : [
        SELECT
          Id,
          ParticipantAccountId,
          ParticipantContact.Name,
          ParticipationStatus,
          StartDate,
          Agreed_Total__c,
          Discount__r.Code__c,
          Discount_Approval_Status__c,
          Billing_Status__c
        FROM CourseOfferingParticipant
        WHERE
          CourseOfferingId = :offeringId
          AND ParticipantAffiliation = 'Student'
        WITH USER_MODE
        ORDER BY ParticipantContact.Name
      ]) {
        RosterRow row = new RosterRow();
        row.enrolmentId = p.Id;
        row.learnerAccountId = p.ParticipantAccountId;
        row.learnerName = p.ParticipantContact.Name;
        row.status = p.ParticipationStatus;
        row.startDate = p.StartDate;
        row.agreedTotal = p.Agreed_Total__c;
        row.discountCode = p.Discount__r?.Code__c;
        row.discountApproval = p.Discount_Approval_Status__c;
        row.billingStatus = p.Billing_Status__c;
        roster.rows.add(row);
        if (SeatService.SEAT_STATUSES.contains(p.ParticipationStatus)) {
          taken++;
        }
      }
      roster.seatsTaken = taken;
      return roster;
    } catch (Exception e) {
      throw AppException.toAura(e);
    }
  }

  /** Classes a learner can join: open or running, optionally for one course and branch. */
  @AuraEnabled(cacheable=true)
  public static List<CourseOffering> getEnrollableClasses(
    Id courseId,
    Id branchId
  ) {
    try {
      String query =
        'SELECT Id, Name, LearningCourseId, LearningCourse.Name, Branch__r.Name, Delivery_Mode__c, Class_Status__c, ' +
        'EnrollmentCapacity, Seats_Taken__c, Seats_Available__c, StartDate, EndDate, PrimaryFaculty.Name ' +
        'FROM CourseOffering WHERE Class_Status__c IN (\'Open\', \'In Progress\')';
      if (courseId != null) {
        query += ' AND LearningCourseId = :courseId';
      }
      if (branchId != null) {
        query += ' AND Branch__c = :branchId';
      }
      query += ' ORDER BY StartDate ASC NULLS LAST LIMIT 100';
      return (List<CourseOffering>) Database.queryWithBinds(
        query,
        new Map<String, Object>{
          'courseId' => courseId,
          'branchId' => branchId
        },
        AccessLevel.USER_MODE
      );
    } catch (Exception e) {
      throw AppException.toAura(e);
    }
  }

  /** The classes one learner may join, and how. */
  public class ClassChoice {
    /** "classes": learning-centre enrolment; "college": join a programme section. */
    @AuraEnabled
    public String mode = 'classes';
    /** Why nothing (or something specific) is offered; null when classes are listed. */
    @AuraEnabled
    public String message;
    @AuraEnabled
    public Id programmeEnrolmentId;
    @AuraEnabled
    public List<CourseOffering> classes = new List<CourseOffering>();
  }

  private static final String CLASS_FIELDS =
    'SELECT Id, Name, LearningCourseId, LearningCourse.Name, Branch__r.Name, Delivery_Mode__c, Class_Status__c, ' +
    'EnrollmentCapacity, Seats_Taken__c, Seats_Available__c, StartDate, EndDate, PrimaryFaculty.Name ' +
    'FROM CourseOffering ';

  /**
   * Only the classes this learner applied for and was approved for.
   * A college student is offered the sections of their own programme, campus,
   * academic year and year of study (joined through the academic record, not
   * a learning-centre enrolment). A learning-centre learner is offered open
   * classes of the courses on their approved applications (Admit, or an offer
   * made or accepted) that they are not already in. From an application the
   * classes of that application's course are offered, as before.
   */
  @AuraEnabled
  public static ClassChoice getClassesForLearner(
    Id learnerId,
    Id courseId,
    Id branchId,
    Id applicationId
  ) {
    try {
      ClassChoice choice = new ClassChoice();
      if (learnerId == null) {
        throw new AppException('Choose the learner first.');
      }
      RecordAccess.assertReadable(learnerId);

      // College: the student's own programme sections.
      List<Programme_Enrolment__c> programmes = [
        SELECT Id, Status__c
        FROM Programme_Enrolment__c
        WHERE
          Student__c = :learnerId
          AND Status__c IN ('Provisional', 'Enrolled')
        WITH SYSTEM_MODE
        ORDER BY CreatedDate DESC
        LIMIT 1
      ];
      if (!programmes.isEmpty()) {
        Programme_Enrolment__c pe = programmes[0];
        choice.mode = 'college';
        choice.programmeEnrolmentId = pe.Id;
        if (pe.Status__c == 'Provisional') {
          choice.message = 'The fee is not yet received; the section is allotted once the student is enrolled.';
          return choice;
        }
        CollegeAcademicController.EnrolmentPanel panel = CollegeAcademicController.getEnrolmentPanel(
          pe.Id
        );
        if (String.isNotBlank(panel.currentSection)) {
          choice.message =
            'Already in section ' +
            panel.currentSection +
            '. Change sections from the academic record.';
          return choice;
        }
        Set<String> sectionIds = new Set<String>();
        for (CollegeAcademicController.Option o : panel.sectionsThisYear) {
          sectionIds.add(o.value);
        }
        if (!sectionIds.isEmpty()) {
          choice.classes = (List<CourseOffering>) Database.queryWithBinds(
            CLASS_FIELDS + 'WHERE Id IN :ids ORDER BY Name',
            new Map<String, Object>{ 'ids' => sectionIds },
            AccessLevel.SYSTEM_MODE
          );
        }
        if (choice.classes.isEmpty()) {
          choice.message = 'No section is open yet for this programme, campus and year. Open one in Class set-up.';
        }
        return choice;
      }

      // Learning centre: courses from approved applications.
      Set<Id> courseIds = new Set<Id>();
      Set<Id> offeringIds = new Set<Id>();
      if (applicationId != null || courseId != null) {
        if (courseId != null) {
          courseIds.add(courseId);
        }
      } else {
        for (IndividualApplication a : [
          SELECT Learning_Course__c, Requested_Offering__c
          FROM IndividualApplication
          WHERE
            AccountId = :learnerId
            AND College_Mode__c = FALSE
            AND (Decision__c = 'Admit'
            OR Offer_Status__c IN ('Offered', 'Accepted'))
          WITH SYSTEM_MODE
        ]) {
          if (a.Learning_Course__c != null) {
            courseIds.add(a.Learning_Course__c);
          }
          if (a.Requested_Offering__c != null) {
            offeringIds.add(a.Requested_Offering__c);
          }
        }
        if (courseIds.isEmpty() && offeringIds.isEmpty()) {
          choice.message = 'This learner has no approved application. Approve an application (Admissions Review) before enrolling.';
          return choice;
        }
      }
      Set<Id> already = new Set<Id>();
      for (CourseOfferingParticipant p : [
        SELECT CourseOfferingId
        FROM CourseOfferingParticipant
        WHERE ParticipantAccountId = :learnerId
        WITH SYSTEM_MODE
      ]) {
        already.add(p.CourseOfferingId);
      }
      String query =
        CLASS_FIELDS +
        'WHERE Class_Status__c IN (\'Open\', \'In Progress\') AND Id NOT IN :already';
      if (!courseIds.isEmpty() && !offeringIds.isEmpty()) {
        query += ' AND (LearningCourseId IN :courseIds OR Id IN :offeringIds)';
      } else if (!courseIds.isEmpty()) {
        query += ' AND LearningCourseId IN :courseIds';
      } else if (!offeringIds.isEmpty()) {
        query += ' AND Id IN :offeringIds';
      }
      if (branchId != null) {
        query += ' AND Branch__c = :branchId';
      }
      query += ' ORDER BY StartDate ASC NULLS LAST LIMIT 100';
      choice.classes = (List<CourseOffering>) Database.queryWithBinds(
        query,
        new Map<String, Object>{
          'already' => already,
          'courseIds' => courseIds,
          'offeringIds' => offeringIds,
          'branchId' => branchId
        },
        AccessLevel.USER_MODE
      );
      if (choice.classes.isEmpty()) {
        choice.message = 'No open class matches the approved application. Open a class for that course in Class set-up.';
      }
      return choice;
    } catch (Exception e) {
      throw AppException.toAura(e);
    }
  }

  @AuraEnabled
  public static EnrolmentService.Preview previewEnrolment(
    EnrolmentService.EnrolmentRequest request
  ) {
    try {
      return EnrolmentService.preview(request);
    } catch (Exception e) {
      throw AppException.toAura(e);
    }
  }

  @AuraEnabled
  public static EnrolmentService.EnrolmentResult enrol(
    EnrolmentService.EnrolmentRequest request
  ) {
    try {
      return EnrolmentService.enrol(request);
    } catch (Exception e) {
      throw AppException.toAura(e);
    }
  }

  @AuraEnabled
  public static void withdraw(
    Id enrolmentId,
    String reason,
    Date effectiveDate
  ) {
    try {
      EnrolmentService.withdraw(enrolmentId, reason, effectiveDate);
    } catch (Exception e) {
      throw AppException.toAura(e);
    }
  }

  @AuraEnabled
  public static void decideDiscount(Id enrolmentId, Boolean approve) {
    try {
      EnrolmentService.decideDiscount(enrolmentId, approve);
    } catch (Exception e) {
      throw AppException.toAura(e);
    }
  }

  @AuraEnabled
  public static List<Account> searchLearners(String term) {
    try {
      List<Account> learners = new List<Account>();
      for (Account person : LearnerService.searchPeople(term)) {
        if (LearnerService.isLearner(person.KEM_Role__c)) {
          learners.add(person);
        }
      }
      return learners;
    } catch (Exception e) {
      throw AppException.toAura(e);
    }
  }
}
