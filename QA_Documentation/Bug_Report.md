# Bug Report

44 confirmed defects, all fixed. BUG-A23 was fixed after the audit, once the owner had decided.

| Severity | Found | Fixed | Open |
|---|---|---|---|
| Critical | 0 | 0 | 0 |
| High | 10 | 10 | 0 |
| Medium | 17 | 17 | 0 |
| Low | 17 | 17 | 0 |

White box testing on 24 December 2026 found 19 more defects (2 High, 4 Medium, 13 Low), all fixed. They are listed in [White_Box_Test_Report.md](White_Box_Test_Report.md) and are not counted in the table above.

**Retest** names the test or browser case that passes after the fix. BUG-A12 was found by reading code and could not be reproduced here. Its fix is reviewed, not proven.

## Withdrawn
An early finding said the Protection tool silently ignores unsupported conditions. It was wrong: those conditions cannot be selected. BUG-A02 is a different fault found while checking it.

## Fixed after the audit
### BUG-A23 (Medium): Data
- **Problem:** Period dates are stored only on the phone. Signing in on another phone shows no cycle data, although the privacy page says data "follows you across devices".
- **Root cause:** Cycle history was never part of the synced profile.
- **Fix:** Period dates, cycle length and period length are saved to the account. Dates from two phones are combined, and the newest change to each date wins. Nothing is uploaded until the user accepts a new notice, because the old one said the dates stay on the phone.
- **Retest:** TC-E26, cycle_sync_test.dart, test_cycle.py

## Fixed: High
### BUG-S03 (High): Protection
- **Problem:** Three contraception ratings looked safer than the published tables: injectables when breastfeeding under 6 weeks (2, should be 3), hormonal IUD with gestational trophoblastic disease (1, should be 4), combined methods with gallbladder disease (2, should be 3).
- **Root cause:** Wrong values in the ratings table. Where the source splits a condition, the milder group had been used.
- **Fix:** Values corrected; the strictest sub-group is used and this rule is written next to the table.
- **Retest:** test_qa_api.py

### BUG-S12 (High): Chat safety
- **Problem:** A crisis warning could be switched off again by a second note from the AI in the same reply.
- **Root cause:** Later values overwrote earlier ones.
- **Fix:** A safety flag, once set, stays set.
- **Retest:** test_qa_chat_and_db.py

### BUG-S13 (High): Chat safety
- **Problem:** Crisis words in her own message raised no warning from the server if the AI missed them.
- **Root cause:** Only the AI decided.
- **Fix:** Her own words are always checked too.
- **Retest:** test_qa_chat_and_db.py

### BUG-S14 (High): Chat safety
- **Problem:** Common wording ("no reason to live", curly apostrophes, several Urdu phrases) was not recognised.
- **Root cause:** Word list too short.
- **Fix:** List widened: English, Urdu, and Urdu in English letters.
- **Retest:** test_qa_chat_and_db.py

### BUG-S17 (High): Chat safety
- **Problem:** The app has an urgent-care banner, but the server could never trigger it.
- **Root cause:** The AI was never told to report urgent physical symptoms.
- **Fix:** Instruction and flag added.
- **Retest:** test_qa_chat_and_db.py; browser TC-E13

### BUG-A01 (High): Doctor report, insights
- **Problem:** Only the latest period was counted, and a period with one marked day was reported as lasting 1 day.
- **Root cause:** Past starts are kept in a separate list that the report never read, and marking a new period un-marked the old one.
- **Fix:** The report and insights read every start. Usual length is used when only the first day is known.
- **Retest:** qa_regression_test.dart

### BUG-A03 (High): Cycle
- **Problem:** Ovulation was placed in the middle of the cycle, which is wrong unless the cycle is 28 days (35-day cycle: day 17 instead of 21).
- **Root cause:** Wrong rule: half the cycle length.
- **Fix:** 14 days before the next period.
- **Retest:** qa_regression_test.dart; TC-E08

### BUG-A06 (High): Safety
- **Problem:** The app recognised crisis words in English only.
- **Root cause:** No Urdu word list.
- **Fix:** Urdu script and Urdu in English letters added.
- **Retest:** qa_regression_test.dart; TC-E11

### BUG-A07 (High): Privacy, profile
- **Problem:** A slow download could show one person's profile after sign-out, or overwrite an edit made while loading.
- **Root cause:** The result was used without checking who was signed in now.
- **Fix:** Identity and age of the data are checked when the download arrives.
- **Retest:** qa_regression_test.dart

### BUG-A21 (High): PCOS, diary, report
- **Problem:** A result shown as "Uncertain, needs clinical review" (37.7%) was saved in the diary, and written in the doctor report, as "No PCOS Detected".
- **Root cause:** The screens used two different wordings.
- **Fix:** One wording everywhere.
- **Retest:** qa_regression_test.dart; TC-E17

## Fixed: Medium
### BUG-S01 (Medium): Server API
- **Problem:** A request whose JSON was a list, text or number, or had a field of the wrong type, caused a server error (500).
- **Root cause:** Routes assumed the body was always an object with text fields.
- **Fix:** One shared reader (`json_body`, `text_field`) used by all routes; bad input now gets a 4xx message.
- **Retest:** test_qa_api.py

### BUG-S05 (Medium): Accounts
- **Problem:** Names and passwords had no upper limit.
- **Root cause:** Missing length checks.
- **Fix:** Limits: name 100, password 200, email 254 characters.
- **Retest:** test_qa_security.py

### BUG-S06 (Medium): Accounts
- **Problem:** An expired session kept working until midnight UTC.
- **Root cause:** Two date formats were compared as text.
- **Fix:** Both sides now use the same format.
- **Retest:** test_qa_security.py

### BUG-S07 (Medium): Accounts
- **Problem:** Password guesses were limited per internet address only, so many addresses could keep guessing one account.
- **Root cause:** No per-account counter.
- **Fix:** Also 30 tries per account in 15 minutes.
- **Retest:** test_qa_security.py

### BUG-S09 (Medium): Chat attachments
- **Problem:** A tiny Word file could unzip to gigabytes and exhaust the server.
- **Root cause:** The unzipped size was not checked.
- **Fix:** Files that unzip to more than 50 MB are refused before opening.
- **Retest:** test_qa_security.py

### BUG-S11 (Medium): Profile
- **Problem:** A profile containing NaN was saved but could never be read back by the app.
- **Root cause:** Python writes NaN, which is not valid JSON.
- **Fix:** Refused with a clear message.
- **Retest:** test_qa_security.py

### BUG-S15 (Medium): Chat
- **Problem:** Unusual AI answers crashed the chat or gave an empty bubble.
- **Root cause:** The answer was not validated.
- **Fix:** Validated, with a fallback reply.
- **Retest:** test_qa_chat_and_db.py

### BUG-S16 (Medium): Chat
- **Problem:** The "AI can read my diary" switch did nothing.
- **Root cause:** The server ignored the diary notes.
- **Fix:** The five latest notes are used, only while the switch is on, with size limits.
- **Retest:** test_qa_chat_and_db.py; browser TC-E14

### BUG-S18 (Medium): Chat
- **Problem:** The server could wait minutes for the AI after the app had given up at 30 seconds, blocking the only worker.
- **Root cause:** AI library default waiting time.
- **Fix:** Gives up after about 28 seconds.
- **Retest:** test_qa_chat_and_db.py

### BUG-A02 (Medium): Protection
- **Problem:** Old results stayed on screen after the chosen conditions changed, and could be saved to the diary under the new choice.
- **Root cause:** Results were not cleared.
- **Fix:** Cleared on any change. A note says greyed-out conditions and age are not covered.
- **Retest:** qa_regression_test.dart; TC-E18

### BUG-A04 (Medium): Cycle
- **Problem:** "Fertile now" was shown for up to 5 days after ovulation.
- **Root cause:** Distance was measured in both directions.
- **Fix:** Only the 5 days before and the day itself.
- **Retest:** qa_regression_test.dart

### BUG-A08 (Medium): Cycle
- **Problem:** Un-marking a period start did not move the cycle back, and it returned after a restart.
- **Root cause:** Only the mark was removed.
- **Fix:** The previous start becomes current and is saved.
- **Retest:** qa_regression_test.dart

### BUG-A09 (Medium): Data
- **Problem:** One damaged daily log hid the whole history.
- **Root cause:** All logs were read as one unit.
- **Fix:** Damaged days are skipped.
- **Retest:** qa_regression_test.dart

### BUG-A10 (Medium): Privacy, chat
- **Problem:** Each chat message also sent age, marital status, mood answers, contraception and cycle details to the server, which the privacy page did not mention.
- **Root cause:** Old request format.
- **Fix:** Only recent diary notes are sent, and only while the switch is on.
- **Retest:** qa_regression_test.dart; TC-E14

### BUG-A15 (Medium): Cycle
- **Problem:** Adding an older period in the calendar made it the current one.
- **Root cause:** The last tapped date always won.
- **Fix:** The latest start always counts.
- **Retest:** qa_regression_test.dart

### BUG-A16 (Medium): PCOS
- **Problem:** The form said "Skip what you don't know" although every value is required, and an incomplete form gave no visible message.
- **Root cause:** Wrong wording; errors off screen.
- **Fix:** Wording corrected; message shown and the page moves to the fields.
- **Retest:** qa_regression_test.dart; TC-E15

## Fixed: Low
### BUG-S02 (Low): Server API
- **Problem:** Unknown addresses, wrong methods and crashes returned web pages the app could not read.
- **Root cause:** No JSON handler for errors raised by Flask.
- **Fix:** JSON error handler with plain messages.
- **Retest:** test_qa_api.py

### BUG-S04 (Low): Accounts
- **Problem:** Text such as `a@b` or an address with line breaks was accepted as an email.
- **Root cause:** Only the presence of "@" was checked.
- **Fix:** Shape check on sign-up and code requests.
- **Retest:** test_qa_security.py

### BUG-S08 (Low): Accounts
- **Problem:** Sign-in answered faster for unknown emails, which could reveal who has an account.
- **Root cause:** No password check was done for unknown emails.
- **Fix:** An equal check is always done.
- **Retest:** test_qa_security.py

### BUG-S10 (Low): Chat, insights
- **Problem:** With no AI key set, users saw server set-up instructions, including the setting name.
- **Root cause:** Internal error text was sent to the app.
- **Fix:** Friendly message; the detail goes to the server log only.
- **Retest:** test_qa_security.py, test_chat.py

### BUG-S19 (Low): Database
- **Problem:** Account deletion and session clean-up read whole tables.
- **Root cause:** Missing indexes.
- **Fix:** Two indexes, added safely at start-up.
- **Retest:** test_qa_chat_and_db.py

### BUG-S20 (Low): Accounts
- **Problem:** Two sign-ups with one email at the same moment crashed one of them.
- **Root cause:** Check and insert were separate steps.
- **Fix:** One database statement.
- **Retest:** test_qa_chat_and_db.py

### BUG-A05 (Low): Cycle
- **Problem:** On the due day the app said the next period was a whole cycle away.
- **Root cause:** The day counter restarts on that day.
- **Fix:** Shows 0 ("Today").
- **Retest:** qa_regression_test.dart

### BUG-A11 (Low): PCOS
- **Problem:** The server's own explanation of a bad value was hidden, and connections were left open.
- **Root cause:** Generic error; client never closed.
- **Fix:** Message shown; connection closed.
- **Retest:** qa_regression_test.dart

### BUG-A12 (Low): Chat, PCOS notes
- **Problem:** Leaving a page while it was working could cause an internal error, and the microphone was set up as soon as the app opened.
- **Root cause:** No "still open" checks; early set-up.
- **Fix:** Checks added; microphone set up on first tap.
- **Retest:** Code review only. Not reproduced; needs a real phone.

### BUG-A13 (Low): Accounts
- **Problem:** The app accepted malformed emails.
- **Root cause:** Only "@" was checked.
- **Fix:** Same rule as the server.
- **Retest:** qa_regression_test.dart; TC-E03

### BUG-A14 (Low): Data
- **Problem:** Updating from the oldest version lost the list of past periods.
- **Root cause:** One field was missed in the move.
- **Fix:** Field included.
- **Retest:** qa_regression_test.dart

### BUG-A17 (Low): Cycle
- **Problem:** "View Calendar" opened a settings page.
- **Root cause:** Wrong link.
- **Fix:** Opens the calendar.
- **Retest:** qa_regression_test.dart; TC-E09

### BUG-A18 (Low): Accessibility
- **Problem:** The terms box, cycle +/- buttons and several switches had no name for screen readers.
- **Root cause:** Missing labels.
- **Fix:** Labels added. The +/- buttons are tested automatically; the others were not re-tested with a screen reader.
- **Retest:** qa_regression_test.dart (+/- buttons)

### BUG-A19 (Low): Performance
- **Problem:** The profile was downloaded three times when the app opened.
- **Root cause:** Each screen asked separately.
- **Fix:** One shared download.
- **Retest:** qa_regression_test.dart

### BUG-A20 (Low): Home
- **Problem:** Home said "Haven't met yet" after chats, and named a cycle phase with no period date.
- **Root cause:** Chats and missing dates were not considered.
- **Fix:** Both handled.
- **Retest:** qa_regression_test.dart

### BUG-A22 (Low): Layout
- **Problem:** On tablet and desktop the side menu floated in the middle of the screen.
- **Root cause:** It was not stretched to full height.
- **Fix:** Fills the height.
- **Retest:** TC-E22 (browser only)

### BUG-A24 (Low): Language
- **Problem:** In Urdu, Home showed the English mood word ("sad") inside an Urdu sentence.
- **Root cause:** The mood was looked up in lower case.
- **Fix:** Looked up correctly.
- **Retest:** qa_regression_test.dart

## Sources used
- Ovulation: [Cleveland Clinic](https://health.clevelandclinic.org/ovulation-calendar)
- Breastfeeding rating: [WHO medical eligibility criteria](https://www.afro.who.int/sites/default/files/2017-06/9789241549158_eng.pdf)
- Trophoblastic disease and gallbladder ratings: [CDC](https://www.cdc.gov/mmwr/preview/mmwrhtml/rr6205a2.htm)
