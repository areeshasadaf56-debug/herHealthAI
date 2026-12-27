# Requirements Traceability Matrix

Requirements were taken from the project description and the features present in the code.

| ID | Requirement | Module | Test cases | Status |
|---|---|---|---|---|
| R01 | Create an account and verify the email | Accounts | TC-E05, E06, E07, TC-S02, S04 | Verified; real email not tested |
| R02 | Sign in, sign out, reset password | Accounts | TC-E02, E03, E04, E23, E24, TC-S02 | Verified |
| R03 | Private data only for its owner | Security | TC-E25, TC-S02, TC-A01 | Verified |
| R04 | Track periods and see predictions | Cycle | TC-E08, E09, E10, TC-A01, A02 | Verified |
| R05 | Fertile window and ovulation estimate | Cycle | TC-E08, TC-A01 | Verified against the stated rule; an estimate only |
| R06 | Diary, moods and symptoms | Diary | TC-E10, E11, E17, TC-A02 | Verified |
| R07 | PCOS check | PCOS | TC-E15, E16, E17, TC-S04, TC-A01 | Works; clinical accuracy not verified |
| R08 | Endometriosis questions | Endometriosis | TC-E19 | Works; clinical accuracy not verified |
| R09 | Contraception information and eligibility | Protection | TC-E18, TC-S01 | Works; three ratings checked against sources, the rest need a clinician |
| R10 | Chat with Saheli | AI assistant | TC-E12, TC-S03 | Verified with a stand-in AI only |
| R11 | Support for crisis and urgent symptoms | Safety | TC-E11, E13, TC-S03, TC-A01 | Verified with a stand-in AI only |
| R12 | AI privacy switches | Privacy | TC-E14, TC-S03, TC-A01 | Verified |
| R13 | Doctor report and weekly insights | Reports | TC-E20, TC-A01, A02 | Verified, except sharing the PDF from a phone |
| R14 | English and Urdu | Language | TC-E21, TC-A02 | Verified |
| R15 | Phone, tablet and desktop | Layout | TC-E22, TC-A02 | Verified in Chromium |
| R16 | Data survives restart and damage | Data | TC-A01, TC-S03 | Verified |
| R17 | Data follows the user to a new phone | Data | TC-E26 | Yes: profile, diary, period dates (BUG-A23), and since 27 December 2026 symptoms, moods and flow (cycle_sync_test.dart, test_cycle.py, two-phone browser check). |
| R18 | Premium and daily chat limit | Premium | TC-S04, TC-A02, TC-E20 | Verified; real payments do not exist yet |
| R19 | Reminders and app lock | Device | TC-A02 | Logic verified; needs a real phone |
| R20 | Daily database backup | Server | TC-S04 | Verified by its tests; not on the live server |
| R21 | Learn and search | Content | TC-E27, E28 | Pages open; content not clinically reviewed |
