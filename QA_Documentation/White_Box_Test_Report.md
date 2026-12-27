# White Box Test Report

**Date:** 24 December 2026

## Result
White box testing found **19 new defects: 2 High, 4 Medium and 13 Low. All 19 are fixed.** One question about the endometriosis check needs a clinician, and three known weaknesses were left open. Two of them were fixed on 27 December 2026; see below.

| | App | Server |
|---|---|---|
| Automatic tests before | 482 passed | 287 passed |
| Automatic tests after | 564 passed | 477 passed |
| Lines run by the tests | 71.5% to 77.7% | 92.2% to 98.8% |
| Branches run by the tests | 57.9% to 64.2% | See note |

- **App logic** (services, models, account and cycle code): lines went from 82.3% to 89.5%, and branches from 75.4% to 83.3%. The rest of the app is screens and drawing code.
- **Server:** lines and branches together went from 90% to 98%, counting only the server's own files. Older reports include the test files, so their figure is higher.

White box testing means the tests were designed by reading the code. The other documents in this folder test the software from the outside.

## How it was tested
| Method | What was done |
|---|---|
| Code reading | The server code and the app code that makes decisions or handles data were read path by path |
| Statement and branch coverage | Measured before and after; new tests were aimed at the parts that never ran |
| Boundary values | Each limit tested on the limit and one step past it (password length, email length, scores, attempts) |
| Decision tables | Chat safety flags (4 combinations) and the endometriosis check (9 rows around scores 4 and 8) |
| Path testing | Every kind of answer the server can give to the chat, the account calls and the contraception checker |
| Complexity | Server only: average 3.5 per function (low). The most complex is the chat request handler, at 27 |
| Planted mistakes (mutation testing) | Server only: 77 small mistakes were put into a copy of the code to see whether the tests notice |

**Proof.** The tests for the defects were first run on the old code. On the server 31 checks failed, and in the app 20 failed; they pass after the fixes. WB-A11 was found later and was proved the same way.

**Planted mistakes.** The tests noticed 67 of 77. Four of the others showed real gaps in the tests, which now have tests of their own. The other six do not change what the software does.

## Defects found and fixed
### High
| ID | Problem | Fix |
|---|---|---|
| WB-S01 | If someone signed up with her email address before she had entered her code, their password could end up on her account | The password now goes with the emailed code, so only the owner of the mailbox sets it. If the app no longer has her password, she chooses a new one with "Forgot password?" |
| WB-S02 | Seven contraception ratings, for four conditions, were milder than the strictest WHO group. For example, combined pills for heavy smokers aged 35 or over showed 3, not 4 | Values corrected (table below) |

### Medium
| ID | Problem | Fix |
|---|---|---|
| WB-S03 | Some crisis phrases were known to the app but not the server, or the other way round, such as "hurting myself" and an Urdu spelling of suicide with a space | Both sides recognise them |
| WB-A01 | After about 14 months without a logged period, a reminder was planned in the past. That error stopped the later reminders, including the pill reminder | Dates always move to the future, and one failed reminder no longer stops the rest |
| WB-A02 | A profile change made offline was replaced by the server copy if the app closed before it was sent | Unsent changes are remembered and sent next time |
| WB-A03 | The "last changed" time had no time zone, so the wrong copy could win between phones in different zones | Saved in universal time |

### Low
| ID | Problem |
|---|---|
| WB-S04 | Weekly insights crashed if the AI sent the wrong kind of list |
| WB-S05 | The text "false" from the AI was read as yes, which could show a safety banner for no reason |
| WB-S06 | A demo Premium request with the wrong kind of plan crashed |
| WB-S07 | Half an emoji in a text field crashed the request |
| WB-S08 | Some email failures gave a general server error in place of the "could not send" message |
| WB-A04 | On a shared phone, a late answer about one person's Premium could apply to the next person |
| WB-A05 | On a shared phone, a late "session ended" answer could sign out the next person |
| WB-A06 | An unreadable value from the AI could clear saved data, and a huge number could make the profile unreadable |
| WB-A07 | The word "endocrinologist" brought up the endometriosis suggestion |
| WB-A08 | A web page sent in place of an answer showed a wrong message in chat and insights |
| WB-A09 | Day counts could be one day out when the clocks change |
| WB-A10 | A report made on the 31st could leave out some days |
| WB-A11 | The delete and clear-memory dialogs could not be drawn in a debug build. The clear-memory dialog was checked in a release build in Chromium and worked there, so released apps are probably not affected |

### Ratings changed (WB-S02)
| Condition | Method | Was | Now |
|---|---|---|---|
| Smoking, age 35 or over | Combined pill, patch, ring | 3 | 4 |
| Migraine without aura | Combined pill, patch, ring | 2 | 3 |
| Breastfeeding, under 6 weeks after birth | Hormonal and copper IUD | 1 | 3 |
| Not breastfeeding, shortly after birth | Combined pill, patch, ring | 3 | 4 |
| Not breastfeeding, shortly after birth | Hormonal and copper IUD | 2 | 3 |

WHO splits these conditions into smaller groups, such as cigarettes a day. The app does not ask for that detail, so it shows the strictest group. Sources: [WHO criteria, 5th edition](https://afro.who.int/sites/default/files/2017-06/WHO_RHR_15.07_eng.pdf), [WHO wheel](https://iris.who.int/server/api/core/bitstreams/7606432f-42e0-4fbf-8bf9-342bb17c6e3a/content), [combined methods after birth](https://postpartumfp.srhr.org/methods/combined-hormonal-methods), [IUD after birth](https://postpartumfp.srhr.org/methods/iud-insertion-copper-or-hormonal). The rest of the ratings table was not checked again.

## Needs a decision
**Endometriosis check.** With severe period pain for 6 months or more, answering "No" to "is it painful to use the toilet?" still counts as a sign, so she is told to see a doctor. The code probably did not intend this. It was **not** changed, because the result is the careful one: [NICE guidance](https://www.nice.org.uk/guidance/ng73/chapter/recommendations) says one symptom is enough to suspect endometriosis. The recommendation is to keep it and ask a clinician to confirm. A test records how it works today.

## Known weaknesses
| Weakness | Level |
|---|---|
| App lock: the wait after wrong PINs started again if the app was restarted. **Fixed on 27 December 2026** (app_lock_test.dart) | Low |
| App lock: if the phone's secure storage could not be read, the app opened without a PIN. **Fixed on 27 December 2026** (app_lock_test.dart) | Medium |
| Editing the profile on two phones at once could overwrite one of the changes. **Fixed on 27 December 2026** (profile_two_phones_test.dart) | Medium |

## Not tested
| Not tested | Why |
|---|---|
| Real phones: notifications, microphone, fingerprint, sharing files | No device here. These calls make up much of the reminder code that never runs in tests |
| The live server | Nothing was deployed to it |
| Real AI answers and real email | Stand-ins were used |
| Planted mistakes in the app | Done for the server only |
| Many screen paths | The Contraception screen (51% of lines), Settings (46%) and the chat screen (57%) are the least covered |
| Medical accuracy | Needs a clinician |

## Run the tests again
- **Server:** `python -m pytest`. The new files are `tests/test_whitebox_defects.py` and `tests/test_whitebox_paths.py`.
- **App:** `flutter test --coverage --branch-coverage`. The new files are `test/whitebox_defects_test.dart` and `test/whitebox_paths_test.dart`.
