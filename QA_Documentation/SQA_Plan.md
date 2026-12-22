# SQA Plan

## Project overview
Wellness Saheli is a women's health app in English and Urdu. The app is written in Flutter for Android, iPhone and web. The server is Python (Flask) with SQLite database files. Saheli chat uses an AI model from Groq, and the PCOS check uses a scikit-learn model.

## Scope
**Included:** app code, server code, database, sign-in, security, AI assistant, speed, screen sizes and both languages.

**Not included:** the live server, real user data, app-store release and clinical validation.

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

## Objectives
1. Prove each fault with a test before changing code.
2. Repair faults without removing features or changing the design.
3. Show that existing features still work.
4. State clearly what was not tested.

## Quality standards
- The quality areas follow ISO/IEC 25010 (function, reliability, security, usability, performance, compatibility, maintainability). This is a guide, not a certification.
- Security checks were guided by the OWASP Top 10.
- Health information should not look safer than published guidance.

## Test strategy
| Level | How |
|---|---|
| Unit and component | Automatic tests of app and server code |
| Integration and API | Requests to the server with a temporary database |
| End to end | The built web app in Chromium with a local server, made-up accounts and a stand-in AI |
| Security | Automatic tests, dependency check, code scan, secret search |
| Regression | All old and new tests, run on the final code |

**Pass rule:** no open Critical or High defects, all automatic tests passing, both parts building.

## Severity
| Level | Meaning |
|---|---|
| Critical | Widespread data loss or exposure, or the app cannot be used |
| High | Misleading health information, missed safety warning, or private data at risk |
| Medium | A feature gives a wrong result or fails in some cases |
| Low | Minor or cosmetic |

## Tools
flutter test, flutter analyze, pytest, pytest-cov, Playwright with Chromium, ruff, bandit, pip-audit, GitHub Actions.

## Roles
| Role | Who |
|---|---|
| Owner and approver | Project owner |
| Test planning, testing and repair | Claude (AI assistant) |
| Clinical review | **To be assigned** |
| Testing on real phones | **To be assigned** |
