# Regression Test Report

## What changed
- **App:** cycle rules, doctor report, insights, profile loading, chat request, PCOS wording, crisis words, form checks, labels and the side menu.
- **Server:** request reading, sign-in, chat, three ratings and two indexes.

No feature was removed and no data was deleted.

## Regression results
| Check | Result |
|---|---|
| All 420 original app tests | Pass |
| All original server tests, and the merged backup tests | Pass |
| All new tests | Pass |
| flutter analyze | 0 errors, 1 style note (there before) |
| Web version builds | Pass |
| Server starts and its databases pass an integrity check | Pass |
| Sign in, diary, chat and log out in the final build | Pass |
| Android and iPhone builds | Not finished when this was written. GitHub builds both on pull request 22. |

## Update after the audit (22 December 2026)
The owner chose to store period dates on the server, so BUG-A23 is now fixed: 44 of 44 defects are fixed and none is open. The tables above and below show the audit as it was measured, before this change.

| Check after the change | Result |
|---|---|
| App automatic tests | 473 of 473 passed, 16 of them new. One of the 473 failed in the full run because it held the old privacy wording; it was updated and its file re-run. |
| Server automatic tests | 272 of 272 passed, 25 of them new |
| TC-E26 (second device), in Chromium with a local server | Passed: dates appear on the second device, and a correction made there reaches the first |
| Real phones, and the live server | Not tested |

## Existing tests whose expected result was changed
| Test | Change | Why |
|---|---|---|
| Ovulation day (`cycle_math_test.dart`) | 21-day cycle: 10 to 7. 35-day cycle: 17 to 21. | The old rule was wrong (BUG-A03) |
| Reminder test data (`reminder_plan_test.dart`) | Uses the new rule | Same reason |
| Chat without an AI key (`test_chat.py`) | Error 500 naming the setting, to 503 with a friendly message | The old test expected the leak (BUG-S10) |

## Remaining issues
- BUG-A12: the fix needs checking on a real phone.
