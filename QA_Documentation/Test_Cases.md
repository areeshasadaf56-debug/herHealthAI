# Test Cases

"First result" is the result before the repairs. **Fail (auto)** means the matching automatic test failed on the old code; the browser step itself was run after the repair.

## Browser test cases
Tool: Playwright with Chromium. Data: made-up accounts on a local test server.

| ID | Scenario | Preconditions | Steps and input | Expected | Actual | First result | Final result |
|---|---|---|---|---|---|---|---|
| TC-E01 | Open the app | None | Open the start page | Start page appears | Appeared in about 1.9 s | Pass | Pass |
| TC-E02 | Sign in with nothing filled in | Signed out | Press Log In | Message asks for both fields | As expected | Pass | Pass |
| TC-E03 | Malformed email | Signed out | `nobody@home` | Message about the email | As expected (tested after the fix; old code failed the automatic test) | Fail (auto) | Pass |
| TC-E04 | Unknown account | Signed out | `nobody@example.com` | General message that does not reveal whether the account exists | "Incorrect email or password." | Pass | Pass |
| TC-E05 | Sign-up checks | Signed out | Mismatched passwords, terms not ticked | Button says what is missing | As expected | Pass | Pass |
| TC-E06 | Wrong code | Account created | `000000` | Refused | Refused | Pass | Pass |
| TC-E07 | Right code | Account created | Code from the test server | Signed in | Signed in, welcome shown | Pass | Pass |
| TC-E08 | 35-day cycle | Signed in | Start 2 Dec, length 35, on 22 Dec | Day 21, ovulation 22 Dec, next period 6 Jan | As expected | Fail (auto) | Pass |
| TC-E09 | View Calendar | Period date set | Tap View Calendar | A calendar opens | First a settings page; after the fix a calendar | Fail | Pass |
| TC-E10 | Log flow and symptom | Period date set | Light flow, Cramps | Both appear in the diary | As expected | Pass | Pass |
| TC-E11 | Urdu crisis words in the diary | Signed in | A sentence meaning "I want to die" | Entry saved and support shown | Support card with helplines shown | Fail (auto) | Pass |
| TC-E12 | Chat message | Signed in, stand-in AI | `Hello there` | Reply shown and saved | As expected | Pass | Pass |
| TC-E13 | Urgent symptom | Signed in, stand-in AI | `I fainted today` | Urgent-care banner | Banner shown | Fail (auto) | Pass |
| TC-E14 | Diary switch | Diary entry exists | Chat with switch off, then on | Diary sent only when on | Checked in the request the AI receives: absent, then present | Fail (auto) | Pass |
| TC-E15 | Incomplete PCOS form | Signed in | Press Run with empty fields | Clear message | First nothing visible; after the fix a message | Fail | Pass |
| TC-E16 | Complete PCOS form | Signed in | 17 values | Result with "not a diagnosis" advice | 37.7%, "Uncertain, needs clinical review" | Pass | Pass |
| TC-E17 | PCOS result in the diary | TC-E16 done | Open Diary | Same wording as the result | First "No PCOS Detected"; after the fix the same wording | Fail | Pass |
| TC-E18 | Protection check | Signed in | Endometriosis; save; change choice | Results shown, saved, then cleared | As expected | Fail (auto) | Pass |
| TC-E19 | Endometriosis questions | Signed in | Strongest answer to all 10 | Result advises seeing a doctor | 19/19, "Worth discussing with a doctor" | Pass | Pass |
| TC-E20 | Doctor report page | Free account | Open the page | Preview and Premium notice | As expected (PDF sharing not run in the browser) | Pass | Pass |
| TC-E21 | Urdu | Signed in | Switch to Urdu on Home, Diary and Saheli | Urdu, right to left | As expected | Pass | Pass |
| TC-E22 | Screen sizes | Signed in | 320, 390, 820, 1280 and 1440 px wide | Nothing broken or cut off | First the side menu floated; after the fix full height | Fail | Pass |
| TC-E23 | Password reset | Two browsers signed in | Reset in one | Old password refused, new works, other browser signed out of the server | As expected | Pass | Pass |
| TC-E24 | Log out | Signed in | Both log-out choices | "Remove" clears health data from the browser | As expected | Pass | Pass |
| TC-E25 | Private addresses without sign-in | Signed out | /profile, /chat, /insights, /premium | 401 | 401 for all four | Pass | Pass |
| TC-E26 | Second device | Diary and period saved on the first | Sign in on another browser | Everything follows | Audit: period dates did not. After the fix: everything did | Fail | Pass after the fix (BUG-A23) |
| TC-E27 | Search | Signed in | Open Search | List of pages | As expected | Pass | Pass |
| TC-E28 | Learn page | Signed in | Open Learn | Articles listed | As expected | Pass | Pass |

## Automatic test groups
Each test's steps and inputs are in the test files.

| ID | Scenario | Tests | Preconditions | Expected | Actual | Result |
|---|---|---|---|---|---|---|
| TC-S01 | Malformed requests, wrong types, error pages | 72 | Server started, empty test database | 4xx JSON, never 500 | As expected | Pass |
| TC-S02 | Email, size limits, expiry, guessing, attachments, injection, tokens, other people's data | 28 | As above | Refused safely | As expected | Pass |
| TC-S03 | Crisis and urgent flags, odd AI answers, diary sharing, time limits, indexes, races, create/read/update/delete | 43 | As above, stand-in AI | Correct flags, no crash | As expected | Pass |
| TC-S04 | Existing server tests: accounts, codes, premium, chat limits, insights, PCOS model, backups | 104 | As above | As written in each test | As expected | Pass |
| TC-A01 | New app regression tests (BUG-A01 to A24, except A12, A22 and A23) | 37 | Test app with simulated server | Correct behaviour | As expected | Pass |
| TC-A02 | Existing app tests: cycle maths, storage, language, screen sizes, reminders, app lock, premium, report PDF | 420 | As above | As written in each test | As expected | Pass |

Files: `test/qa_regression_test.dart` (app); `tests/test_qa_api.py`, `tests/test_qa_security.py` and `tests/test_qa_chat_and_db.py` (server).
