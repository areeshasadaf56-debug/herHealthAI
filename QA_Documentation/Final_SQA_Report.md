# Final SQA Report

**Audit date:** 22 December 2026

## Decision
**Ready for a presentation and a small supervised pilot, once the two pull requests are merged and the server is updated. Not ready for public release or for medical use.**

There are no open Critical or High defects. Public release still needs a clinician's review, tests on real phones and the items under "Remaining risks".

## Update after the audit (22 December 2026)
The owner chose to store period dates on the server, so BUG-A23 is now fixed: 44 of 44 defects are fixed and none is open. The tables below show the audit as it was measured, before this change.

| Check after the change | Result |
|---|---|
| App automatic tests | 473 of 473 passed, 16 of them new. One of the 473 failed in the full run because it held the old privacy wording; it was updated and its file re-run. |
| Server automatic tests | 272 of 272 passed, 25 of them new |
| TC-E26 (second device), in Chromium with a local server | Passed: dates appear on the second device, and a correction made there reaches the first |
| Real phones, and the live server | Not tested |

## White box testing (24 December 2026)
A later round of testing, designed from the code, found and fixed 19 more defects (2 High, 4 Medium, 13 Low). App tests: 564 passed. Server tests: 477 passed. See [White_Box_Test_Report.md](White_Box_Test_Report.md). The tables below are from the original audit.

## Summary
| Measure | Value |
|---|---|
| Confirmed defects | 44 (0 Critical, 10 High, 17 Medium, 17 Low) |
| Fixed | 43 |
| Open | 1 (Medium), fixed after the audit |
| Final tests | 731 of 732 passed (99.9%) |
| Code size | 40.3 KLOC (app 37.7, server 2.6; non-blank lines, without translations and tests) |
| Defect density | 44 / 40.3 = 1.09 defects per KLOC |
| Coverage | App 71%, server 95% including test files |

## Most important repairs
1. Crisis words in Urdu are recognised, and urgent medical symptoms can trigger the urgent-care banner.
2. An uncertain PCOS result is no longer recorded as "No PCOS Detected".
3. The doctor report includes past periods.
4. Fertile days are correct for cycles that are not 28 days.
5. Three contraception ratings match published guidance.
6. One person's data can no longer appear after signing out.

## Final checks
| Check | Result |
|---|---|
| Web app builds | Yes |
| Android and iPhone versions build | Yes, on GitHub (pull request 22) |
| Server starts and connects to the database | Yes, locally |
| Main journeys work | Yes, in Chromium. One wording fix (BUG-A24) came after that run and has its own automatic test. |
| Sign-in works and private data is protected | Yes |
| Features preserved | Yes |
| No open Critical defects | Yes |

## Remaining risks
| Risk | Level | Next step |
|---|---|---|
| Health content, ratings and scores not reviewed by a clinician | High | Ask a gynaecologist to review before patients use it |
| PCOS model trained on 540 records from one clinic | High | Present as a screening demo, never a diagnosis |
| Real AI answers not evaluated | High | Test a list of questions with a clinician |
| Not tested on real phones | Medium | Try the test build on one Android phone and one iPhone |
| Editing the diary or profile on two phones at once could overwrite changes. **Fixed on 27 December 2026** (profile_merge_test.dart, profile_two_phones_test.dart). Not tried on real phones | Medium | Update every phone that uses the same account: older versions of the app still overwrite |
| Free hosting: one worker, little space, no monitoring | Medium | Move to paid hosting before real use |
| Chat depends on one outside AI company | Medium | Have a plan for outages |
| Very large histories (over 250 KB) stopped syncing. **Fixed on 27 December 2026**: only the oldest AI chat messages stay on the phone, everything else syncs (profile_two_phones_test.dart) | Low | None |

## Not tested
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
