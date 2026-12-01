# Development prompts — College Admissions simple demo (new org, new repo)

These are the prompts to give Claude, one stage at a time, to build the design in
`COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md` in a new Salesforce org and a new repository.

## How to use this file

1. Create the new folder and the new org. Copy `COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md` into the new folder at `docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md`, and this file at `docs/DEVELOPMENT-PROMPTS.md`.
2. Open the new folder in Claude Code and paste **Prompt 0**. It is run once.
3. Paste the stage prompts in order, **one per session**. Start a new session for each stage so the context stays small; everything Claude needs to remember is written to `CLAUDE.md` and `docs/PROGRESS.md` by Prompt 0.
4. At the end of each stage Claude gives you click-through steps. Do them in the org before starting the next stage. If something is wrong, tell Claude in the same session.
5. Replace the three placeholders before pasting:
   - `<NEW_ORG_ALIAS>`: the alias of the new org (for example `ktcollege`).
   - `<OLD_REPO_PATH>`: `G:\Kasetti Tech\All Projects\Education Cloud\Kasetti-Education-Management`
   - `<SITE_NAME>`: the name you want for the public and student site (for example `College Portal`).

| Stage | Builds | Design sections |
|---|---|---|
| 0 | Project, rules, org check | 0, 9 |
| 1 | Data model and permission sets | 1, 6 |
| 2 | Admin set-up screen and demo data | 8, 10 |
| 3 | Public application form with document upload | 2 (Step 1) |
| 4 | AI screening and routing | 2 (Step 2), 3 |
| 5 | Counsellor list, review and Invite for Interview | 2 (Step 3) |
| 6 | Principal screen: interviews and Dean list | 2 (Step 4), 3 |
| 7 | Fee window and payment | 2 (Step 5) |
| 8 | Originals collected and Admit | 2 (Steps 6, 7) |
| 9 | Class allocation | 2 (Step 8) |
| 10 | Student portal | 4 |
| 11 | HOD and Teacher read-only screens | 4 |
| 12 | Fonts, demo script, end-to-end check | 0, 11, 12 |

---

## Prompt 0 — Project set-up and standing rules (run once)

```text
I am starting a new Salesforce project in this empty folder. The full requirement is in
docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md. Read all of it before doing anything; it is the
source of truth for this project and every later session will refer to it by section number.

Background you need: this is a demo of a college admissions system for a manager who
rejected an earlier version for being over-engineered. He wants one simple, linear flow
and nothing else. So in this project, simple is a requirement: do not add features,
fields, screens or options that the design does not ask for, even when they seem useful.
If you think something is missing, tell me and let me decide.

The earlier version lives at <OLD_REPO_PATH>. Treat it as a read-only reference: you may
read its classes, components and objects to reuse ideas and code (design section 9 lists
what is worth taking), but never change anything in that folder, and copy only what the
simple flow needs. Much of that code carries features we are leaving behind (follow-up
logs, lead conversion, timetables, learning-centre enrolment), so read before copying and
strip those parts.

The new org's alias is <NEW_ORG_ALIAS>. It is already authenticated with the sf CLI.

In this session, please:

1. Check the org before designing anything: edition, whether Education Cloud objects
   (IndividualApplication, LearningProgram, CourseOffering, CourseOfferingParticipant),
   Person Accounts, Experience Cloud (digital experiences) and Einstein / Prompt Builder
   are available, and how many internal and community licences exist. Section 6 of the
   design says to use standard Education Cloud objects where they exist; where the org
   does not have one, use a custom object with the same purpose and record the choice.
   Tell me if something the design depends on is missing and needs enabling in Setup
   (for example Person Accounts or digital experiences), with the exact Setup steps.

2. Create a standard SFDX project here (force-app, API version matching the org), with
   Prettier (Apex and LWC), ESLint, Jest for LWC, and a .gitignore. Initialise git and
   make the first commit. Do not create a remote; I will add it.

3. Write CLAUDE.md with the standing rules for every later session:
   - docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md is the source of truth; keep it simple.
   - Naming: one short prefix for all custom metadata (propose one, for example KC_ for
     classes and kc for LWCs) and use it everywhere.
   - Apex: bulk-safe, with sharing by default, user-mode queries where the user's access
     should apply, one trigger per object calling a handler class, a single AppException
     type whose message is shown to the user, no hard-coded Ids.
   - LWC: plain language labels a college clerk understands, no Salesforce jargon on
     screen, base font size larger than the default (the manager asked for bigger fonts;
     define it once in a shared stylesheet so stage 12 only has to tune it).
   - Every Apex class has a test class with real assertions; every stage ends with the
     tests passing in the org.
   - The Principal and the Dean are one user with one permission set (design section 0,
     rule 4).
   - Each stage ends with: deploy to <NEW_ORG_ALIAS>, run the tests, update
     docs/PROGRESS.md, commit, then give me numbered click-through steps to check the
     stage in the org.
   - Ask me before deleting data, granting permissions beyond the design, or enabling
     org features.

4. Create docs/PROGRESS.md with the stage list from docs/DEVELOPMENT-PROMPTS.md (stages
   1 to 12), each marked not started, and a "Decisions" section. Record there the org
   findings and the object choices from step 1.

Finish by telling me what the org has, what is missing, the prefix you chose, and
anything I must do in Setup before stage 1.
```

---

## Prompt 1 — Data model and permission sets

```text
Stage 1: data model and permission sets. Read CLAUDE.md, docs/PROGRESS.md and sections 1
and 6 of docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first.

Build every object and field in section 6, using the object choices recorded in
docs/PROGRESS.md. Details that the table in section 6 leaves short:

- Campus: name, short code, Principal (lookup to User; this same user acts as Dean),
  university/board code.
- Programme: name, type picklist (Engineering, Diploma, PUC, Degree), duration in years,
  number of semesters (BE 4 years / 8 semesters, PUC 2 years / no semesters), department,
  HOD (lookup to User), and a checkbox "Needs entrance exam" (true for Engineering only;
  the public form uses it to hide CET/COMEDK fields for PUC).
- Intake (campus + programme + stream + academic year): stream name (BE CSE, BE
  Mechanical, BE AI, BE Electronics, PCMB, PCMC, Commerce, BBA, BCom), total seats,
  lateral-entry seats, "Open for applications" checkbox.
- Quota seats per intake: quota picklist (CET, COMEDK, Management, SNQ), seats, seats
  taken. Seats taken must never exceed seats; enforce it.
- Eligibility rule: programme, reservation category (General, OBC, SC, ST, Minority),
  minimum percentage, entrance exam (KCET, COMEDK, None), maximum rank, and the
  Management Quota thresholds (minimum PUC percentage, default 80; acceptable gap below
  cut-off, default 10; reject gap, default 15), active checkbox.
- Document requirement: programme, document type picklist (SSLC Marks Card, PUC Marks
  Card, Diploma Marks Card, Entrance Rank Card, Aadhaar, PAN, Category Certificate,
  Photo), required checkbox, display order.
- Application: every field in section 6, plus application number (auto-number), guardian
  name and phone (optional), applicant email and mobile, date of birth, privacy consent,
  Management Quota opt-in, quota finally allotted, Dean decision / reason / decided on,
  interview date-time / outcome / remarks, payment due by, fee amount, fee status
  (Not Due, Payment Due, Paid, Lapsed), admitted on, admitted by, roll number.
  The stage picklist uses exactly the values listed under the table in section 6.
- Application document: application, document type, the uploaded file (ContentVersion
  link), AI status (Pending, Verified, Mismatch, Unreadable), AI remark, Originals
  Collected checkbox with collected-by and collected-on.
- Fee price, payment (mode picklist: Online Transfer, DD, Cheque, Card; reference number;
  bank; amount; date; received by; receipt number auto-number), section, student
  enrolment, subject assignment, academic holiday: as in section 6.

Rules to build into the model, not only the screens, because they are the manager's
non-negotiables (section 0):
- An application cannot reach stage Admitted unless fee status is Paid and every required
  document has Originals Collected ticked.
- Stage can only move forward along the path in section 6 (or to Lapsed, Withdrawn,
  Dean Rejected). Put the allowed transitions in one Apex class so every later stage
  uses it; do not scatter stage checks across controllers.
- Originals Collected, once ticked, records who and when and cannot be edited by a
  counsellor afterwards (admin only), because it is the audit trail of physical custody.

Permission sets, one per actor in section 1: Counsellor, Principal (this one covers the
Dean list too), HOD, Teacher, Admin, plus the guest-user and student-portal access that
later stages will need (create them now, empty where nothing is known yet). HOD and
Teacher get read access only, to their own department's or subject's students. Use
sharing so a counsellor sees their campus's applications and the Principal sees their
campus's; keep organisation-wide defaults private for applications, documents and
payments.

Do not build screens, tabs or automation in this stage beyond the trigger rules above.
Write tests for the stage-transition class and the three rules. Then follow the
end-of-stage routine in CLAUDE.md. For the click-through, tell me which objects to open
in Object Manager and what to check.
```

---

## Prompt 2 — Admin set-up screen and demo data

```text
Stage 2: admin set-up screen and demo data. Read CLAUDE.md, docs/PROGRESS.md and sections
8 and 10 of docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first. The old repo has a set-up
screen (kemCollegeSetup, CollegeSetupController) worth reading for layout ideas, but it
does far more than we need.

Build one Lightning app, "College Admissions", and one set-up page in it that only the
Admin permission set can open. It has one simple tab per item in section 8:

- Campuses: add / edit; choose the Principal user (label it "Principal (also Dean)").
- Programmes and streams: programme with type, years, semesters, HOD; under each, its
  intakes for an academic year with total and lateral seats.
- Seats by quota: for an intake, an editable grid of CET / COMEDK / Management / SNQ
  seats. Show the total and refuse to save if quota seats add up to more than the
  intake's total seats.
- Eligibility rules: editable grid per programme and category, including the three
  Management Quota thresholds.
- Documents: per programme, which documents are needed, required or optional, order.
- Fees: per programme, quota and year of study, the amount and effective date; plus one
  text setting, "Management Quota fee bracket shown on the public form", default "₹ XXX".
  The manager was explicit that there is no dynamic pricing: one static text, no formula.
- General: fee window in days (default 3), roll-number format, academic year.
- Calendar: list of holidays for the year with add / edit / delete and a CSV import
  (date, name, type).

Keep each tab to a plain table with inline editing and a Save button. No wizards.

Then write a re-runnable seed script (anonymous Apex or a data plan under scripts/) that
loads the demo data in section 10: two campuses; BE with CSE, Mechanical, AI and
Electronics; PUC with PCMB, PCMC and Commerce; BBA and BCom; seats per quota; fee prices;
eligibility rules with the numbers in section 10; document requirements (PUC asks only
for SSLC marks card plus ID; Engineering asks for PUC marks card, entrance rank card,
Aadhaar, optional PAN and category certificate); sections A and B for year 1 of each
intake; the 2026-27 holidays including Dasara and Christmas vacations and the public
holidays. Running it twice must not create duplicates.

Also create the demo users in section 10 if licences allow (Counsellor "Haridas",
Principal, HOD Mechanical, one Teacher) and assign the permission sets; if licences are
short, tell me and I will decide. Ask before running the seed in the org.

Tests for the controller, Jest for the grid validation, then the end-of-stage routine.
```

---

## Prompt 3 — Public application form with document upload

```text
Stage 3: the public application form. Read CLAUDE.md, docs/PROGRESS.md, and section 0 and
section 2 Step 1 of docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first. The old repo's
kemPublicCollegeEnquiry and kemInputRules are the starting point; that form has no file
upload, and it shows entrance fields to PUC applicants, both of which the manager
rejected.

Create an Experience Cloud site named <SITE_NAME> with a public page "Apply" that works
without login. The applicant is a student or a guardian with no Salesforce user; nothing
on this page may need a licence.

The form is one component with clear steps and large text:

1. Choose: campus, then programme, then stream. Only intakes marked open are offered.
   As soon as a stream is chosen, show its minimum eligibility in plain words (for
   example "2nd PUC 45% or above (40% for SC/ST/OBC). KCET rank up to 20,000 or COMEDK
   rank up to 15,000") and the seats left.
2. Applicant: first and last name, date of birth, mobile, email, gender, address;
   reservation category; guardian name and phone (optional). Validate mobile as 10
   digits and email format as the user types.
3. Marks, driven by the programme: PUC asks only for SSLC/10th percentage, board and
   year. Engineering asks for 2nd PUC percentage, board and year, plus entrance exam
   (KCET or COMEDK) and rank. Lateral entry asks for the diploma percentage. A PUC
   applicant must never see CET, COMEDK, rank or quota fields.
4. Documents: the list comes from the document requirements for that programme, each row
   with its own upload button, a required/optional tag, the file name once uploaded and
   a remove link. Accept PDF, JPG, PNG up to 5 MB each. Submit is blocked until every
   required document is uploaded.
5. Management Quota: one checkbox, "I am open to a Management Quota (payment) seat", with
   the fee bracket text from set-up shown beside it. If the marks entered are below the
   cut-off, show a gentle note that the application will be reviewed by the Principal
   and suggest ticking the box; do not block submission. Ineligible applicants are
   allowed to apply (they go to the Dean list).
6. Consent checkbox and Submit.

On submit: create the person account (match an existing one by email + mobile instead of
duplicating), the application at stage Submitted, and one application-document record
per upload with AI status Pending. Show a thank-you screen with the application number
and send an acknowledgement email. Do not create a user.

Guest-user security matters here because this page is open to the internet: the guest
user gets create access only through the Apex controller, cannot read back any record
(the thank-you screen shows only what the controller returns), uploads are attached to
the application server-side, file type and size are checked on the server as well as the
browser, and the controller rejects intake Ids that are not open. Add a simple
honeypot field against bots.

Tests (including a guest runAs), Jest for the programme-driven fields and the
required-document block, then the end-of-stage routine. For the click-through give me
the public URL and two runs: one BE CSE applicant and one PUC PCMB applicant.
```

---

## Prompt 4 — AI screening and routing

```text
Stage 4: automatic screening and routing. Read CLAUDE.md, docs/PROGRESS.md, section 2
Step 2 and section 3 of docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first. The old repo's
AdmissionRuleService, CollegeQuotaService and CollegeSeatService hold the rule and seat
logic worth reusing.

Before building, ask me one question: which AI should read the documents? Check the org
first and offer what is actually available: Einstein / Prompt Builder if the org has it,
otherwise a callout to the Claude API through a Named Credential. Either way, put the AI
behind one Apex interface with a second, rule-only implementation that needs no AI, so
the demo still works if the AI is unavailable, and choose between them with one setting.

When an application is submitted, run asynchronously (the public form must return
immediately):

1. Document check, per uploaded document: is it the document type it claims to be, does
   the name on it match the applicant, and do the marks or rank on it match what was
   typed (allow a small tolerance for percentages). Result per document: Verified,
   Mismatch or Unreadable, with a one-line remark in plain words such as "Marks card
   shows 78.4%, form says 87%".
2. Eligibility, from the configured rules, never from the AI's opinion: minimum
   percentage for the applicant's category, entrance rank within the cut-off where the
   programme needs an entrance exam, and a seat free in the stream for the quota.
3. Result on the application: Eligibility = Eligible (shown green) or Not Eligible (shown
   red), and a short AI remark that states the reason, for example "Eligible: PUC 82%,
   KCET rank 14,200, 12 CET seats left" or "Not eligible: KCET rank 31,000 is beyond
   20,000".
4. For Not Eligible or Management Quota opt-in, also work out the Management Quota
   recommendation from the thresholds in set-up: PUC at or above 80% recommends; a gap
   below the cut-off of up to 10% is acceptable; more than 15% is "Not recommended";
   between 10% and 15% is "Borderline — Principal to decide". Add the Management seats
   left. This text is what the Principal reads on the Dean list.
5. Route: Eligible and no Management opt-in goes to the counsellor (stage Screened,
   route Counsellor). Not Eligible, or Management opt-in, goes to the Dean list (stage
   With Dean, route Dean). A document Mismatch or Unreadable does not change the route
   by itself, but it is shown clearly so the counsellor or Principal sees it.

The AI output is advice shown to staff; it never admits or rejects anyone. Store the raw
AI response on the document record for audit. If the AI call fails, mark the document
"Unreadable — check manually", still run the rule-based eligibility, and do not leave the
application stuck in Submitted.

Add a "Re-run screening" action for the Admin only. Tests with a mocked AI covering:
eligible, not eligible on rank, not eligible on percentage, reserved-category relaxation,
no seats left, Management opt-in, each threshold band, and AI failure. Then the
end-of-stage routine; for the click-through, have me submit three applications from the
public form (green BE CSE, red with 82% PUC opting Management, PUC PCMB) and say where
to see each result.
```

---

## Prompt 5 — Counsellor list, review and Invite for Interview

```text
Stage 5: the counsellor's screens up to the interview invitation. Read CLAUDE.md,
docs/PROGRESS.md, section 0, section 2 Step 3 and the Counsellor row of section 4 of
docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first.

This is the screen the manager criticised most. He wants the counsellor to open an
eligible applicant, see everything is in order, and press one button. So there is no
"Log follow-up", no call outcome (Dialed / Not Reached / Interested), no lead or
opportunity wording, no convert button, and no way for the counsellor to upload a file.

Build, in the College Admissions app:

1. "Applications" list for the counsellor: one row per application with applicant name,
   application number, stream, category, percentage, rank, a green "Eligible" or red
   "Not Eligible" pill, current stage in plain words, and applied date. Filters: campus,
   programme, stream, stage, and a search box. Default view: "Ready to invite" (Eligible
   and not yet invited, plus those the Principal approved from the Dean list). Red
   applications still with the Principal appear greyed with "With Principal (Dean
   list)" and cannot be actioned.

2. Application page, one clean summary with large text:
   - Header: name, application number, stream, campus, the eligibility pill and the AI
     remark.
   - Details: category, marks, entrance exam and rank, contact details, guardian.
   - Documents: read-only list of what the student uploaded, each with a View link
     (opens a preview) and the AI status and remark. No upload, replace or delete.
   - Seats: seats left in the stream and in the applicant's quota.
   - A progress strip showing the stages from Screened to Allocated with the current one
     highlighted, so the audience can follow the flow.
   - Exactly one main action for the current stage. In this stage that action is
     "Invite for Interview".

3. Invite for Interview: opens a small panel showing the Principal's calendar for the
   chosen day as free and busy slots (30-minute slots within working hours, skipping
   holidays from the academic calendar and anything already on the Principal's Salesforce
   calendar). The counsellor picks a date and a free slot and confirms. On confirm:
   create the event on the Principal's calendar linked to the application, set the stage
   to Invited with the interview date and time, and send the message by email, SMS and
   WhatsApp:
   "Congratulations {name}. You are invited to meet the Principal of {campus} on {date}
   at {time}. Please bring all your original documents. Application no. {number}."
   The button is disabled, with the reason shown, if the applicant is not eligible and
   not approved by the Principal, if no seat is left, or if a required document is
   missing.
   Allow "Change interview time" until the interview outcome is recorded; it moves the
   event and sends an updated message.

4. Messaging: one MessageService with email, SMS and WhatsApp channels behind an
   interface. Email sends for real. For SMS and WhatsApp, ask me whether I have a
   provider; if not, build a stub that records the message in a Message Log object
   (channel, to, text, status) so the demo can show what was sent. Show the sent
   messages on the application page under "Messages".

Tests for slot calculation (busy slots, holidays), the disabled-button reasons, and the
message content; Jest for the list filters and the invite panel. Then the end-of-stage
routine.
```

---

## Prompt 6 — Principal screen: interviews and Dean list

```text
Stage 6: the Principal's screen. Read CLAUDE.md, docs/PROGRESS.md, section 0 rule 4,
section 2 Step 4, all of section 3 and the Principal row of section 4 of
docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first. The old repo's InterviewService and
CollegeExceptionFlowTest show the earlier interview and Dean-exception logic.

The Principal and the Dean are the same person: one user, one permission set, one page
with three tabs. Do not create a separate Dean user, app or permission set.

Tab 1, "Interviews": today's and upcoming interviews from the Principal's calendar, each
with applicant, stream, time and the eligibility pill. Opening one shows the same
read-only summary the counsellor sees (reuse the component). Two actions: "Approve —
willing to join" and "Reject", with a remarks box (required on Reject). Approve sets the
stage to Interviewed (Approved), notifies the counsellor (bell notification and the
application moves to their "Ready for fee" view). Reject closes the application and
sends the applicant a polite message. The approval can be recorded only on or after the
interview date.

Tab 2, "Dean list": applications that screening routed here — Not Eligible (red) and
those who opted for Management Quota. Each row: applicant, stream, percentage, rank, the
pill, the Management Quota recommendation from stage 4 (Recommended / Borderline / Not
recommended) and Management seats left for that stream. Opening one shows the summary
plus the AI remark in full and any counsellor note. Two actions: "Approve for
Management Quota" and "Reject" (reason required). Approve is blocked when no Management
seat is left, with that reason shown. Approve sets the allotted quota to Management,
reserves the seat, records Dean decision / by / on, and returns the application to the
counsellor's "Ready to invite" view, from where it follows the normal path (invite,
interview, fee, originals, admit). Reject closes it and informs the applicant.
Add a small "Note for the Principal" box on the counsellor's application page for red
applications only; it is the "counsellor notes" in section 3.

Tab 3, "Admitted students": the final master list — name, roll number, stream, quota,
admitted date, section — with filters by programme and quota and a total per stream.
Read-only.

No fee negotiation or price editing anywhere on this page; the manager ruled out dynamic
pricing.

Tests: approve and reject on both tabs, the seat block, the date rule, and that a
counsellor cannot perform Principal actions. Jest for the tabs. Then the end-of-stage
routine; the click-through uses the three applications from stage 4.
```

---

## Prompt 7 — Fee window and payment

```text
Stage 7: the fee step. Read CLAUDE.md, docs/PROGRESS.md, section 0 rule 3 and section 2
Step 5 of docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first. The old repo's BillingService,
CollegeFeeSetupService and the record-payment part of kemFinanceDesk are the reference;
leave the rest of the finance desk behind.

The rule this stage exists to enforce: the fee is paid before the student is admitted,
and the student has at most three days to pay. Until then the student is not admitted,
has no roll number and no portal login.

On the counsellor's application page, when the Principal has approved the interview:

1. Main action "Set fee and due date". It shows the first-year fee picked from the fee
   prices for the programme, the allotted quota and year 1 (read-only; if no price is
   configured, say so and point to set-up), and the due date, which defaults to today +
   the fee-window days from set-up and cannot be later than that. Confirm sets fee
   status to Payment Due, stage to Payment Due, and sends the applicant a message with
   the amount, the due date and the ways to pay.
2. A clear banner while payment is due: "Payment due by {date} — {n} days left", turning
   amber on the last day.
3. Main action "Record payment": mode (Online Transfer, DD, Cheque, Card); reference
   number, labelled by mode (UTR number / DD number / Cheque number / Card slip number)
   and required; bank for DD and cheque; amount; payment date. For the demo the full
   first-year fee is paid in one payment: refuse a different amount with a clear
   message. Saving sets fee status to Paid, stage to Paid, generates the receipt number,
   and shows "Paid" in green.
4. A daily scheduled job: applications still Payment Due after the due date become
   Lapsed, the reserved seat is released, and the applicant and counsellor are informed.
   An Admin-only "Reopen" action sets a new due date if a seat is still free.
5. A reminder message on the day before the due date.

Only the Counsellor and Admin can record a payment; a payment record cannot be edited or
deleted after saving (a wrong entry is corrected by an Admin-only "Cancel payment" with
a reason, which keeps the original record).

Tests: due-date limit, wrong amount, each mode's required fields, the lapse job
including seat release, reopen. Then the end-of-stage routine.
```

---

## Prompt 8 — Originals collected and Admit

```text
Stage 8: original documents and the official admission. Read CLAUDE.md,
docs/PROGRESS.md, and section 2 Steps 6 and 7 of
docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first. The old repo's CollegeDocumentService,
CollegePortalAccessService, PortalAccessService (portal user creation through a
platform event that runs as an admin), ProgrammeEnrolmentService and CollegeUsnService
are the reference.

Part A — Originals. After the fee is Paid, the Documents section of the counsellor's
application page gains a tick box per document, "Original collected", and a "Mark all
collected" button. Each tick stamps who and when, shown beside it. The boxes are
disabled before payment, with the reason. When every required document is ticked the
stage becomes Originals Collected. This is the permanent record that the college holds
the student's originals, so a counsellor cannot untick; only an Admin can, with a reason.

Part B — Admit. The main action "Admit" appears only when the fee is Paid and all
required originals are collected; otherwise it is disabled and lists what is still
missing. One click does all of this, in one transaction where possible:
1. Stage Admitted, admitted on / by.
2. Roll number from the format in set-up (for example campus code + year + stream code +
   running number), unique, never reused.
3. The student enrolment record for year 1 of the intake (no section yet).
4. Admission Letter as a PDF: college and campus name, student name, application number,
   roll number, programme and stream, academic year, quota, date, Principal's name.
5. Fee Receipt as a PDF: receipt number, date, amount in figures and words, mode and
   reference number.
6. Both PDFs saved on the application and emailed to the student; SMS and WhatsApp say
   they have been sent.
7. The student portal user, created only now — this is the moment a licence is used —
   with the student permission set, and the password-setup email. A counsellor cannot
   create users, so do this through a platform event handled as an admin user, as the
   old repo does. If no community licence is left, the admission still succeeds and the
   page shows "Portal login pending — no licence available" with an Admin-only retry.

Admit must be safe to press twice (no second roll number, user or letter).

Tests: the Admit block before payment and before originals, roll-number uniqueness
under bulk, idempotency, user creation through the event, the no-licence path. Then the
end-of-stage routine; in the click-through tell me which mailbox to check for the letter,
the receipt and the password link, and remind me that email deliverability must be set
to "All email" in Setup.
```

---

## Prompt 9 — Class allocation

```text
Stage 9: class allocation. Read CLAUDE.md, docs/PROGRESS.md and section 2 Step 8 of
docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first. The old repo's
EnrolmentController.getClassesForLearner and kemEnrolModal (college mode) already limit
the choice to the student's own programme; there the join is Dean-only, here it is the
counsellor's step.

After Admit, the counsellor's main action is "Allocate class". It offers only the
sections of the student's own campus, programme, stream, academic year and year 1, each
shown as for example "BE CSE – Year 1 – Section A" with seats left. Full sections are
shown but cannot be chosen. Confirm sets the section on the student enrolment, the stage
to Allocated, and sends the student a message with the class.

The manager's point is that allocation happens once, by the counsellor, and everyone
else just sees it. So the same allocation must make the student appear, with no further
step by anyone: in the student's own portal (stage 10), in the HOD's list for that
department and the teachers' lists for that year's subjects (stage 11). Set up the
sharing or query design for that now and record it in docs/PROGRESS.md so stages 10 and
11 use it.

An Admin-only "Change section" corrects a mistake; nobody else can move a student.

Tests: only own-programme sections offered, full section refused, the counsellor can
allocate, HOD and Teacher cannot. Then the end-of-stage routine.
```

---

## Prompt 10 — Student portal

```text
Stage 10: the student portal. Read CLAUDE.md, docs/PROGRESS.md and the Student row of
section 4 of docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first. The old repo's
kemPortalCollege and CollegePortalService are the reference.

On the <SITE_NAME> site, add the logged-in student area. Only an admitted student has a
login, so nobody sees this before paying the fee. Everything is read-only and shows only
the logged-in student's own data.

Home shows, in large clear cards:
- Name, photo if uploaded, roll number, programme and stream, class and section (or
  "Class not yet allotted"), HOD's name, Principal's name, campus.
- Programme structure: for Engineering four years with eight semesters, the current one
  highlighted; for PUC two years (1st PUC, 2nd PUC), no semesters. Driven by the
  programme's years and semesters, not hard-coded.
- Fees: first-year fee shown as "Paid" in green with the receipt number and a link to
  download the receipt; later years listed as "Not yet due".
- Academic calendar: a simple month view for the academic year where working days are
  plain and public holidays, Dasara vacation and Christmas vacation are marked, with a
  list of holidays below. This is the only "timetable": the manager ruled out
  subject-wise, teacher-wise or slot-wise timetables, so do not build one or leave room
  for one on screen.

Tabs: Attendance, Marks / Results (laid out semester-wise), My Documents, Transport,
Library. My Documents lists the documents the student uploaded when applying, with view
links and "Original held by college" where collected, plus the admission letter and fee
receipt. The other four are placeholders: a tidy empty state such as "Attendance will
appear here once classes begin" — no fake data, no controls.

Security: every query filters on the running user's own contact in Apex; a student must
not be able to read another student's record by changing an Id. Include a test that
proves it.

Tests and Jest, then the end-of-stage routine; the click-through logs in as the admitted
demo student.
```

---

## Prompt 11 — HOD and Teacher read-only screens

```text
Stage 11: HOD and Teacher screens. Read CLAUDE.md, docs/PROGRESS.md and the HOD and
Teacher rows of section 4 of docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first.

Both screens only show lists. The manager removed the HOD's ability to enrol students,
move them between sections, assign teachers or build timetables, and the teacher's
timetable and enrolment controls. There must be no button on either screen that changes
anything.

HOD page: the admitted and allocated students of the HOD's own department — name, roll
number, course / combination (stream), year, section, quota — with a count per year and
section, filters for year and section, a search box and an "Export to CSV" link. The
department comes from the programmes where this user is the HOD.

Teacher page: the subject or subjects assigned to this teacher for the year (from the
subject-assignment data) and, for each, the students of that programme and year — name,
roll number, section — with a count. Subject assignments are demo data loaded by the
seed script; add a few to it (for example Engineering Mathematics I for BE Year 1,
Physics for PCMB) and assign the demo teacher. There is no screen to edit them outside
the Admin's standard record pages.

A student appears on both pages as soon as the counsellor allocates the class in stage
9, with nothing for the HOD or teacher to do.

Tests: an HOD sees only their department, a teacher only their subjects' students,
neither can edit any record (assert the DML fails under their permission set). Then the
end-of-stage routine.
```

---

## Prompt 12 — Fonts, demo script and end-to-end check

```text
Stage 12: finish for the demo. Read CLAUDE.md, docs/PROGRESS.md and sections 0, 5, 11
and 12 of docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md first.

1. Readability: the manager asked for bigger fonts on every screen. Go through each
   page (public form, counsellor list and application page, Principal page, set-up,
   student portal, HOD, Teacher) and make body text, table text, pills and buttons
   comfortably readable when projected in a meeting room. Tune the shared stylesheet
   from Prompt 0 so it stays consistent. Green and red pills must be unmistakable.

2. Leftover check: search the whole project and every screen for anything section 0 or
   section 5 says is out — follow-up logs, call outcomes, lead or opportunity wording,
   counsellor upload, timetable or slot builders, teacher allocation, HOD enrol or
   transfer, hostel, dynamic pricing — and remove it, including unused fields, tabs and
   picklist values. Also remove standard Salesforce buttons and related lists on these
   pages that would distract in the demo.

3. End-to-end test: one Apex test that walks an eligible applicant from submission to
   Allocated, and one that walks a not-eligible Management Quota applicant through the
   Dean list and then the same path. Run the full test suite and report coverage.

4. Walk the acceptance checklist in section 12 item by item against the org and tell me
   honestly which pass and which do not, with what you checked for each.

5. Write docs/DEMO-SCRIPT.md following section 11: the eight steps, for each the login
   to use, the exact clicks, what to say, and what the audience should notice. Include a
   "Before the demo" list (reset demo data, deliverability on, which browser profiles to
   keep logged in as counsellor, Principal, HOD, teacher and student) and a "Reset" script
   that returns the three demo applicants to the start so the demo can be repeated.

6. Add a short "Later, as customisation" page in the same file listing the deferred
   items from section 5, so the presenter can answer "can it also do…?" without it
   being in the build.

Then the end-of-stage routine, and a final summary of what was built, what is stubbed
(for example SMS or WhatsApp without a provider) and anything I still need to do in
Setup.
```

---

## If a stage goes wrong

Paste this in the same session:

```text
Stop and do not change anything yet. Here is what I see in the org: <describe it or
attach a screenshot>. Compare it with what docs/COLLEGE-ADMISSIONS-SIMPLE-DESIGN.md says
should happen at this step, find the cause in the code or configuration, and tell me the
cause and the fix you propose before making it.
```

To resume after a break or a new session mid-stage:

```text
Read CLAUDE.md and docs/PROGRESS.md, then check git status and the last few commits.
Tell me where stage <N> stands — what is done, deployed and tested, and what is left —
and then continue it.
```
