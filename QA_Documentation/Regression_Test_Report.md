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

## Existing tests whose expected result was changed
| Test | Change | Why |
|---|---|---|
| Ovulation day (`cycle_math_test.dart`) | 21-day cycle: 10 to 7. 35-day cycle: 17 to 21. | The old rule was wrong (BUG-A03) |
| Reminder test data (`reminder_plan_test.dart`) | Uses the new rule | Same reason |
| Chat without an AI key (`test_chat.py`) | Error 500 naming the setting, to 503 with a friendly message | The old test expected the leak (BUG-S10) |

## Remaining issues
- BUG-A23: period dates do not follow the user to a new phone.
- BUG-A12: the fix needs checking on a real phone.
