# College Admissions & Management — Simple Demo Design (New Org)

Source: manager review meeting (demo of the Education Admissions & Management System), summary + full transcript.
Purpose: the single end-to-end requirement and design for rebuilding the demo in a **new Salesforce org and new repo**, keeping only what the simple flow needs.

---

## 0. Manager's ground rules (read first)

1. **Keep it simple and linear.** Show only the flow below. Anything extra ("more masala, more ghee") is removed from the demo. Extra ideas are pitched later as post-sale customisation.
2. **Removed from the demo:** CRM follow-up logs, call outcomes (Dialed / Not Reached / Interested), lead-to-opportunity jargon, counsellor-side document upload, dynamic timetable builder, teacher-to-class allocation, HOD enrolment / section transfer, dynamic fee pricing / negotiation.
3. **Sequence is fixed:**
   - Documents are uploaded **by the applicant on the public form**, before any login exists.
   - **Fee is paid before admission.** Admission (and the portal user, which costs a licence) happens only after fee + originals.
4. **Interviewer is the "Principal"** for the demo (configurable later). **The Principal and the Dean are the same person**: one user, one login, one screen. This document calls that person the Principal; "Dean list" is only the name of the Principal's list of not-eligible and Management Quota applications.
5. **Fee window is 3 days** maximum.
6. **Font size larger** on every demo screen.
7. Re-present on Monday/Tuesday.

---

## 1. Actors and portals

| Actor | Licence | What they do |
|---|---|---|
| Applicant / Guardian | None (public site) | Applies, uploads documents, opts into Management Quota |
| Admission Counsellor / Supervisor | Internal user | Reviews green list, invites for interview, records fee, marks originals, admits, allocates class |
| Principal (also the Dean — same person, one user) | Internal user | Has a calendar; interviews; signs off "willing to join". Also handles the Red (not eligible) + Management Quota list: Approve / Reject; final master list |
| HOD | Internal or portal user | **Read-only** list of admitted students of their department |
| Teacher | Internal or portal user | **Read-only** list of students of their subject for the year |
| Student | Community user (created only at admission) | Read-only student portal |

---

## 2. End-to-end flow (happy path — eligible / green)

```
Public form ─► AI screening ─► GREEN ─► Counsellor: Invite for Interview (Principal's calendar)
                    │                          │  SMS + WhatsApp + Email
                    │                          ▼
                    │                 Principal interview (originals shown) ─► Sign-off
                    │                          ▼
                    │                 Counsellor: fee due, 3-day deadline
                    │                          ▼  (paid: UTR / DD / Cheque / Card)
                    │                 Originals Collected (per document)
                    │                          ▼
                    │                 ADMIT ─► Admission Letter + Fee Receipt + Portal user + password link
                    │                          ▼
                    │                 Class allocation (Course – Year – Section) ─► Student / HOD / Teacher portals
                    ▼
                  RED or Management Quota ─► Principal as Dean (AI remarks) ─► Approve ─► back to Counsellor at "Invite"
                                                              └► Reject ─► closed
```

### Step 1 — Online application with document upload (public, no login)
- Public URL (Experience Cloud site, guest user). Student or guardian fills it in one go.
- Picks **Campus → Programme (Engineering / Diploma / PUC / Degree) → Stream / Specialisation**.
  - Engineering: BE Mechanical, BE CSE, BE AI, BE Electronics, BE Civil …
  - PUC: Science PCMB, Science PCMC, Commerce; Degree: BBA, BCom.
  - Entry route: Regular; Lateral (Diploma → BE 2nd year). Evening batch possible later.
- **Minimum eligibility criteria shown** for the chosen stream before entering marks.
- Academic details **depend on the programme** (configured per programme):
  - PUC: SSLC / 10th marks only. **No CET/KCET rank, no quota fields for PUC.**
  - Engineering: 2nd PUC marks + KCET / COMEDK rank (entrance quota fields only here).
- **Reservation category:** General, OBC (2A/2B/3A/3B), SC, ST, Minority/community.
- **Documents list per programme** (configured per course) **with an upload control on each row**: marks cards, entrance rank card, Aadhaar / PAN / ID proof, category certificate. Required vs optional.
- **Management Quota / Payment Seat opt-in**: checkbox "I am open to a Management Quota seat", shows a **static fee bracket placeholder (₹ XXX)**. No dynamic pricing.
- Privacy consent; submit → applicant gets an acknowledgement (application number) by email/SMS.
- Parent details optional (manager: not required for demo).

### Step 2 — Automated AI screening and routing
Runs immediately after submission.
- **Document check** (like the supplier-onboarding flow): each upload read by AI → document type matches, name matches, marks/rank extracted and compared with what was typed. Result per document: Verified / Mismatch / Unreadable.
- **Eligibility** against configured rules:
  - minimum marks (e.g. 2nd PUC ≥ 45% / 40% reserved),
  - entrance cut-off (e.g. KCET rank ≤ 20,000, COMEDK ≤ 15,000),
  - reservation norms per category,
  - seat availability for that stream + quota.
- **Output:** `Eligibility = Green (Eligible) | Red (Not Eligible)` + short AI remark.
- **Routing:**
  - Green → Counsellor list.
  - Red **or** Management Quota opt-in → Dean list (on the Principal's screen).

### Step 3 — Counsellor review and "Invite for Interview"
Counsellor list shows applications with **Green / Red pills**, filter by campus / programme / stream.
Opening a green record shows a clean summary only:
- Applicant, stream, category, marks, rank.
- Documents: **read-only** list of student uploads with AI status (no upload button for the counsellor).
- Eligibility pill + AI remark; seat availability (seats left in stream/quota).
- **Principal's calendar picker** (free slots only).
- One button: **Invite for Interview**. Sends SMS + WhatsApp + Email:
  "Congratulations, you are invited to meet the Principal on {date} at {time} at {campus}. Please bring all original documents."
- No follow-up logs, no call outcomes, no lead/opportunity conversion.

### Step 4 — Principal interview (in person)
- Student comes with originals; Principal explains rules (attendance, discipline, dress), confirms willingness.
- Principal records **Approve (willing to join) / Reject** on the interview record (online sign-off; a physical chit is acceptable but the system holds the decision).
- Student is directed to the counsellor.

### Step 5 — Fee payment window (max 3 days, before admission)
- Counsellor sees Principal's approval, tells the fee (from fee set-up by programme + quota + year).
- Sets **Payment Due By = today + 3 days** (default 3, editable by admin only). Status: **Payment Due**. Student is **not admitted**.
- Records payment: mode = Online transfer (UTR no.), DD (no. + bank), Cheque, Card; amount; date. Status → **Paid**.
- If not paid in 3 days → seat released, status **Lapsed** (scheduled job), applicant informed.

### Step 6 — Original document collection
- After payment the counsellor ticks **Originals Collected** per document (who/when stamped, permanent audit trail).
- Optionally "Originals Returned" later (TC/withdrawal) — keep the field, no screen in demo.

### Step 7 — Official admission and student portal activation
Allowed only when **Fee = Paid and all required originals collected**.
- Counsellor clicks **Admit**.
- System automatically:
  - generates **Admission Letter** (PDF) and **Fee Receipt** (PDF), emails both;
  - assigns **Roll / Enrolment number**;
  - creates the **Student portal user** and sends the password-setup link (licence consumed only here).

### Step 8 — Class allocation and downstream sync
- Counsellor allocates **Course – Year – Section** (e.g. BE CSE – Year 1 – Section A). Only sections of the student's own programme, campus, academic year and year are offered.
- Allocation automatically shows the student in: Student portal, HOD portal (their department), Teacher portal (their subject). No re-enrolment by HOD/teachers.

---

## 3. Branch flow — Not eligible and Management Quota (Dean path)

The Dean here is the Principal: the same person, working from a second list on the same screen.

1. **Routing:** Red applicants and Management-Quota opt-ins appear on the **Dean list** (a separate filtered view on the Principal's screen).
2. **AI pre-check for Management Quota** (secondary criteria, configurable):
   - 2nd PUC marks ≥ 80% even if CET rank is low → "Recommend".
   - Gap below the cut-off ≤ 10% → acceptable; > 15% → "Not recommended" flag.
   - Shows counsellor notes, if any.
3. **Dean decision (by the Principal):** sees Management-Quota seats left; clicks **Approve** or **Reject** (reason required on reject).
4. **Re-entry:** approved → returns to the counsellor at Step 3 and follows the same path (Invite → Principal sign-off → 3-day fee → Originals → Admit → Class).
5. The Principal also has the **final master list of admitted students**.

---

## 4. Portal-by-portal scope

| Portal | Access | Show | Remove / defer |
|---|---|---|---|
| **Public application** | Guest | Campus/programme/stream, criteria, marks by programme, category, per-document upload, Management Quota opt-in with ₹ XXX | CET/quota fields for PUC |
| **Counsellor** | Actionable | Applications with Green/Red pills; read-only docs; Principal calendar picker; **Invite for Interview**; fee recording (UTR/DD/Cheque/Card) with 3-day window; Originals Collected; **Admit**; **Class/Section allocation** | Log Follow-up, call outcomes, lead→opportunity, counsellor upload |
| **Principal (also the Dean)** — one portal, one user | Actionable | Interviews: calendar (slots), today's interviews, Approve/Reject sign-off. Dean list: Red + Management Quota applications with AI remarks; seat counter; Approve/Reject. Master list of admitted students | Fee negotiation / pricing modules |
| **Student** | Read-only, **only after fee + admission** | Name, Roll number, Class/Section, HOD name, Principal name; programme structure **4 years / 8 semesters** (PUC 2 years); 1st-year fee **Paid**; standard annual calendar (working days minus public, Dasara, Christmas holidays); placeholder tabs: Attendance, Semester-wise Marks/Results, Uploaded Documents, Transport, Library | Subject-wise or teacher-wise timetable |
| **HOD** | Read-only | Admitted students of their department: Name, Roll number, Course/Combination, Year, Section | Enrol, section transfer, teacher assignment, timetable |
| **Teacher** | Read-only | Assigned subject and the students of that subject for the year | Timetable, slot scheduling, enrolment controls |

---

## 5. Everything else discussed (record only — not in the demo)

Mentioned in the meeting, intentionally **deferred** as customisation:
- Subject-wise timetable; HOD assigning teachers per subject; teacher's daily class slots (e.g. 9–10, 11–12).
- Section switching by HOD.
- Hostel management / allocation; Transport and Library modules (placeholders only).
- Finance desk deep-dive (beyond fee recording and receipt).
- Dynamic management-quota pricing (₹8–15 lakh by score).
- Evening batch programmes.
- Religion/community-specific quotas beyond the configured category list (configurable, no special logic).
- Unrelated HR item (not this project): Credly closes end of month; new biometric HR/leave app from 1 Dec with holiday list; salary structure so payslip matches bank credit.

---

## 6. Data model (new org)

Use Education Cloud standard objects where they exist; keep custom objects minimal.

| Object | Key fields |
|---|---|
| **Campus** (Account, Record type Campus, or `Campus__c`) | Name, Code, Principal (User — also acts as Dean), VTU/board code |
| **Programme** (`LearningProgram` or `Programme__c`) | Name, Type (Engineering/Diploma/PUC/Degree), Duration Years, Semesters, Department, HOD (User) |
| **Stream / Intake** (`Campus_Programme__c`) | Campus, Programme, Stream (BE CSE, PCMB…), Academic Year, Total seats, Lateral seats |
| **Quota Seats** (`Quota_Seat__c`) | Intake, Quota (CET, COMEDK, Management, SNQ), Seats, Seats taken (roll-up / ledger) |
| **Eligibility Rule** (`Admission_Rule__c`) | Programme, Category, Min %, Entrance exam, Max rank, Mgmt-quota min PUC %, Max gap %, Active |
| **Document Requirement** (`Document_Requirement__c`) | Programme, Document type, Required? |
| **Application** (`IndividualApplication`) | Applicant (Person Account), Intake, Stream, Entry route, Category, Marks (SSLC, PUC %), Entrance exam + rank, Mgmt quota opt-in, Stage, Eligibility (Green/Red), AI remark, Route (Counsellor/Dean), Dean decision + reason, Interview (date/time, Principal, outcome), Payment due by, Fee status, Admitted on, Roll number |
| **Application Document** (`Application_Document__c` + ContentVersion) | Application, Type, File, AI status, AI remark, Originals Collected (bool, by, on) |
| **Fee Price** (`Fee_Price__c`) | Programme, Quota, Year of study, Amount, Effective from |
| **Payment** (`Fee_Payment__c`) | Application, Amount, Mode, UTR/DD/Cheque no., Bank, Date, Received by |
| **Section** (`CourseOffering`) | Intake, Year, Section (A/B), Capacity |
| **Student enrolment** (`Programme_Enrolment__c`) | Student, Intake, Year, Section, Roll number, Status |
| **Subject–Teacher** (`Subject_Assignment__c`) | Programme, Year, Subject, Teacher — data only, for teacher read-only list |
| **Academic Calendar** (`Holiday` or `Academic_Holiday__c`) | Date, Name, Type (Public/Dasara/Christmas) |

**Application stage values:** Submitted → Screened (Green/Red) → With Dean → Dean Approved / Rejected → Invited → Interviewed (Approved/Rejected) → Payment Due → Paid → Originals Collected → Admitted → Allocated. Plus Lapsed, Withdrawn.

---

## 7. Automation

| When | What |
|---|---|
| Application submitted | AI document check + eligibility rules → Green/Red, route, acknowledgement message |
| Invite for Interview | Event on Principal's calendar; SMS + WhatsApp + Email |
| Principal approves (interview) | Notify counsellor; stage = Interviewed |
| Principal approves / rejects on the Dean list | Approved → back to the counsellor list; Rejected → closed, applicant informed |
| Fee due set | Payment Due By = +3 days; reminder on day 2 |
| Daily job | Unpaid past due → Lapsed, seat released |
| Payment recorded | Fee status Paid; receipt number |
| Admit | Roll number; Admission Letter + Fee Receipt PDFs; portal user + password link (run as admin via platform event) |
| Section allocated | Student appears in Student/HOD/Teacher views (sharing by department/subject) |
| Seat counts | Seats taken from ledger per intake + quota; block invite/admit when full |

Messaging: Email (Org-wide address, **Deliverability = All email**), SMS + WhatsApp via one `MessageService` with provider adapters (stub/log in demo if no provider).

---

## 8. Configuration screens (admin only)
- Campuses, programmes, streams, intakes and seats per quota.
- Eligibility rules per programme/category; management-quota AI thresholds (PUC 80%, gap 10%/15%).
- Document requirements per programme.
- Fee prices per programme/quota/year; Management-quota bracket text (₹ XXX).
- Fee window days (default 3).
- Principal per campus (the same user is the Dean); HOD per department.
- Academic calendar holidays (import list for the year).
- Roll-number format.

---

## 9. What to carry over from this repo (Kasetti-Education-Management)

Take these as a starting point and **strip anything outside the simple flow**:

| Carry over | From here | Notes |
|---|---|---|
| Public enquiry/application form | `lwc/kemPublicCollegeEnquiry`, `kemInputRules` | Add per-document upload, hide CET for PUC, add Mgmt-quota opt-in |
| Eligibility rules + versioning | `AdmissionRuleService`, admission rule objects | Keep evaluation; add Green/Red + route |
| Quotas and seat ledger | `CollegeQuotaService`, `CollegeSeatService`, `Seat_Reservation__c` | As is |
| Fee prices by quota | `CollegeFeeSetupService`, `Fee_Price__c`, `FeePriceTriggerHandler`, `BillingService` (price rank) | As is |
| Fee collection by counsellor | `CollegeFeeCollectionTest` paths, `kemFinanceDesk` (record payment part only) | Add 3-day due + lapse job |
| Documents | `CollegeDocumentService`, `DocumentService` | Remove counsellor upload; add Originals Collected per doc |
| Interview / Dean exception | `InterviewService`, `CollegeExceptionFlowTest` | Rename to Principal interview + Dean-list Approve/Reject; both done by the one Principal user (one permission set, not two) |
| Admission wizard / panel | `kemCollegeAdmission`, `CollegeAdmissionController`, `CollegeAdmissionService` | Remove follow-up/log; one action per step |
| Portal user at admit | `CollegePortalAccessService`, `PortalAccessService`, platform-event run-as-admin | As is |
| Enrolment / roll number / USN | `ProgrammeEnrolmentService`, `CollegeUsnService` | As is |
| Section allocation limited to own programme | `EnrolmentController.getClassesForLearner`, `kemEnrolModal` (college mode) | Counsellor can allocate (here it is Dean-only) |
| Student portal | `kemPortalCollege`, `CollegePortalService` | Add 4-yr/8-sem view, calendar, placeholder tabs |
| Admin set-up | `kemCollegeSetup`, `CollegeSetupController` | Trim to section 8 |
| Messaging | `MessageService` | Add WhatsApp/SMS adapters |
| Test factories | `TestDataFactory`, `CollegeTestFactory` | As is |
| Demo script | `docs/COLLEGE-SIMPLE-DEMO-FLOW.md` | Rewrite to match section 2 |

**Do not carry:** follow-up/call logging, lead conversion, timetable/slot builders, HOD enrolment/transfer, teacher allocation screens, learning-centre (school) enrolment paths, dynamic pricing.

**New builds:** AI document verification + Green/Red screening; Principal calendar picker; Dean list with AI remark on the Principal's screen; HOD and Teacher read-only lists; academic calendar; Admission Letter PDF.

---

## 10. Demo data
- 1–2 campuses; programmes BE (CSE, Mech, AI, ECE) and PUC (PCMB, PCMC, Commerce), BBA, BCom.
- Seats per quota (CET, COMEDK, Management, SNQ); fee prices per quota.
- Rules: PUC 2 ≥ 45% (reserved 40%), KCET ≤ 20,000, COMEDK ≤ 15,000; Mgmt: PUC ≥ 80%, gap ≤ 10% ok / > 15% reject.
- Users: Counsellor (Haridas), Principal (one user, also the Dean), HOD Mechanical, one Teacher.
- Applicants: one green BE CSE, one red with 82% PUC opting Management Quota, one PUC PCMB.
- 2026-27 holidays: public, Dasara, Christmas.

---

## 11. Demo script (what to show, in order)
1. Public form: apply for BE CSE, upload documents, see no CET for PUC.
2. AI result: Green and Red pills.
3. Counsellor: open green → read-only docs → pick Principal slot → Invite (show message).
4. Principal: approve.
5. Counsellor: fee due 3 days → record UTR → Paid → Originals Collected → Admit (letter, receipt, portal email) → allocate BE CSE – Y1 – A.
6. Student portal: roll no., section, HOD, Principal, 8 semesters, fee Paid, calendar, placeholder tabs.
7. HOD and Teacher: read-only lists.
8. Principal, Dean list (same login as step 4): red/Management applicant with AI remark → Approve → back to counsellor list.

## 12. Acceptance checklist
- [ ] No portal login exists before fee paid + admitted.
- [ ] Counsellor cannot upload documents.
- [ ] PUC form has no CET/quota fields.
- [ ] Every application shows Green/Red; red and Mgmt go to the Dean list only.
- [ ] Principal and Dean are one user: interviews and the Dean list are on the same login.
- [ ] Invite sends SMS/WhatsApp/Email with date, time, "bring originals".
- [ ] Admit blocked until Paid and originals collected.
- [ ] Unpaid after 3 days → Lapsed.
- [ ] HOD/Teacher cannot enrol, transfer or edit.
- [ ] Fonts enlarged on all demo screens.
