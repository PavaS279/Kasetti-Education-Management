import { createElement } from "lwc";
import KemEnrolModal from "c/kemEnrolModal";
import getClassesForLearner from "@salesforce/apex/EnrolmentController.getClassesForLearner";
import previewEnrolment from "@salesforce/apex/EnrolmentController.previewEnrolment";
import joinSection from "@salesforce/apex/CollegeAcademicController.joinSection";

jest.mock(
  "@salesforce/apex/EnrolmentController.searchLearners",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/EnrolmentController.getClassesForLearner",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/EnrolmentController.previewEnrolment",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/EnrolmentController.enrol",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/CollegeAcademicController.joinSection",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

const flush = () => new Promise((resolve) => process.nextTick(resolve));
const button = (root, label) =>
  [...root.querySelectorAll("lightning-button")].find((b) => b.label === label);

function mount() {
  const element = createElement("c-kem-enrol-modal", { is: KemEnrolModal });
  element.learnerId = "001000000000001";
  element.learnerName = "Ananya Sharma";
  element.branchId = "a0B000000000001";
  document.body.appendChild(element);
  return element;
}

describe("c-kem-enrol-modal", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("lists only the learner's approved classes and previews the price", async () => {
    getClassesForLearner.mockResolvedValue({
      mode: "classes",
      classes: [
        {
          Id: "0kF000000000001",
          Name: "Maths Sat AM",
          EnrollmentCapacity: 3,
          Seats_Taken__c: 1,
          LearningCourse: { Name: "Maths" }
        }
      ]
    });
    previewEnrolment.mockResolvedValue({
      offering: { Name: "Maths Sat AM" },
      blockers: [],
      quote: {
        lines: [
          {
            feePriceId: "a01",
            feeType: "Tuition",
            frequency: "Term",
            unitAmount: 100,
            discountAmount: 0,
            taxAmount: 18,
            total: 118
          }
        ],
        grandTotal: 118,
        warnings: []
      }
    });
    const element = mount();
    await flush();
    expect(getClassesForLearner).toHaveBeenCalledWith({
      learnerId: "001000000000001",
      courseId: null,
      branchId: "a0B000000000001",
      applicationId: null
    });
    const option = element.shadowRoot.querySelector("li.class-option");
    expect(option.textContent).toContain("2 of 3 seats left");
    option.click();
    await flush();
    button(element.shadowRoot, "Next").click();
    await flush();
    expect(previewEnrolment).toHaveBeenCalledWith({
      request: expect.objectContaining({
        learnerAccountId: "001000000000001",
        offeringId: "0kF000000000001"
      })
    });
    expect(
      element.shadowRoot.querySelectorAll("table.quote tbody tr")
    ).toHaveLength(1);
  });

  it("says why nothing is offered without an approved application", async () => {
    getClassesForLearner.mockResolvedValue({
      mode: "classes",
      classes: [],
      message: "This learner has no approved application."
    });
    const element = mount();
    await flush();
    expect(element.shadowRoot.textContent).toContain(
      "This learner has no approved application."
    );
    expect(button(element.shadowRoot, "Next").disabled).toBe(true);
  });

  it("lets a college student join a section of their own programme", async () => {
    getClassesForLearner.mockResolvedValue({
      mode: "college",
      programmeEnrolmentId: "a1E000000000005",
      classes: [
        {
          Id: "0kF000000000009",
          Name: "YLK · BE-CIV · 2026-27 · Y1 · A",
          EnrollmentCapacity: 60,
          Seats_Taken__c: 0,
          LearningCourse: { Name: "BE Civil Engineering" }
        }
      ]
    });
    joinSection.mockResolvedValue("0kP000000000001");
    const element = mount();
    await flush();
    const root = element.shadowRoot;
    expect(button(root, "Next")).toBeUndefined();
    expect(root.querySelector("lightning-input.joining-date")).not.toBeNull();
    root.querySelector("li.class-option").click();
    await flush();
    button(root, "Join section").click();
    await flush();
    expect(joinSection).toHaveBeenCalledWith(
      expect.objectContaining({
        programmeEnrolmentId: "a1E000000000005",
        sectionId: "0kF000000000009"
      })
    );
  });
});
