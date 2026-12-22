# Test Execution Report

## Final results
| | Executed | Passed | Failed | Pass % | Fail % |
|---|---|---|---|---|---|
| App automatic tests | 457 | 457 | 0 | 100% | 0% |
| Server automatic tests | 247 | 247 | 0 | 100% | 0% |
| Browser test cases | 28 | 27 | 1 | 96.4% | 3.6% |
| **Total** | **732** | **731** | **1** | **99.9%** | **0.1%** |

Pass % = passed / executed x 100. The one failure is TC-E26 (BUG-A23). It was fixed and passed after the audit; see Final_SQA_Report.md.

## Test cycles
| Cycle | Code | App tests | Server tests |
|---|---|---|---|
| 1. Baseline | Original | 420 of 420 passed | 96 of 96 passed |
| 2. New tests, to prove the faults | Original | 2 of 34 passed, **32 failed** | 45 of 143 passed, **98 failed** |
| 3. During repair | Partly repaired | 8 failed, caused by a mistake in the BUG-A19 fix, which was then corrected | 4 failed, then corrected |
| 4. Final | Repaired, with the latest `main` | 457 of 457 passed | 247 of 247 passed |

- Three new app tests use code that does not exist in the original app, so they could not run in cycle 2.
- The sign-up race (BUG-S20) was proven separately after its test was made stricter. It failed 5 of 5 runs on the original code.
- Cycle 4 has more server tests because the daily backup and its tests were merged into `main` during the audit.

## Code coverage (measured)
| Part | Lines covered |
|---|---|
| App | 71.0% (10,441 of 14,707) |
| Server | 95% including test files; chat 82%, main server 90%, sign-in helpers 93%, PCOS model 100% |

## Speed, on the test machine
| Request | Middle time | 95% faster than |
|---|---|---|
| List of conditions | 1.5 ms | 2.6 ms |
| Contraception check | 1.5 ms | 1.8 ms |
| Save a 185 KB profile | 5.7 ms | 6.6 ms |
| Load a 185 KB profile | 3.2 ms | 3.8 ms |
| PCOS check | 175 ms | 202 ms |
| Sign in | 90 ms | 93 ms |

- 400 profile loads, 20 at a time: 1.4 s, all successful.
- The web app's main file is 5.7 MB (1.6 MB compressed).
- The free live server will be slower.

## Blocked or skipped
| Not tested | Why |
|---|---|
| Real AI answers (Groq) | No key was used; a stand-in AI answered. Reply quality and medical accuracy are untested. |
| Real email delivery | The test server showed codes on screen instead. |
| Firefox, Safari and Edge | Not available here. Chromium only. |
| Real Android phones and iPhones | No device here. Touch, microphone, fingerprint lock, notifications and file sharing need a phone. |
| The live server | Nothing was run against or deployed to it. |
| Clinical accuracy | Needs a clinician. This includes the ratings table, PCOS model, endometriosis score and health articles. |
| Many users at once | Only a short local check. PythonAnywhere speed was not measured. |
| Full accessibility review | Only labels were checked. |

## Evidence
Screenshots are in [`evidence`](evidence): home, a 35-day cycle, the calendar, endometriosis result, incomplete PCOS form, urgent-care banner, Urdu home and desktop. The replies marked "STUB REPLY" come from the stand-in AI.
