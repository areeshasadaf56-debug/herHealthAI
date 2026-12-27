# Security Audit

All checks ran on test copies. The live server and other people's systems were not touched.

## What was checked
| Area | Result |
|---|---|
| Password storage | Good: scrypt hashes, never readable |
| Session tokens | Good: only a hash is stored |
| Reading or changing another person's data | Refused in tests |
| Private addresses without sign-in | Refused (401) |
| SQL injection on sign-in | No effect; queries use parameters |
| Known holes in server libraries (pip-audit) | None found |
| API keys or passwords in the code | None found by a search for common key formats in the current files. Git history was not searched. |
| Code scan (bandit) | One notice: the server listens on all network addresses when started by hand. This applies to local use only and was accepted. |

## Findings and fixes
| ID | Severity | Finding | Fix | Verified by |
|---|---|---|---|---|
| BUG-S04 | Low | Text such as `a@b` or an address with line breaks was accepted as an email. | Shape check on sign-up and code requests. | test_qa_security.py |
| BUG-S05 | Medium | Names and passwords had no upper limit. | Limits: name 100, password 200, email 254 characters. | test_qa_security.py |
| BUG-S06 | Medium | An expired session kept working until midnight UTC. | Both sides now use the same format. | test_qa_security.py |
| BUG-S07 | Medium | Password guesses were limited per internet address only, so many addresses could keep guessing one account. | Also 30 tries per account in 15 minutes. | test_qa_security.py |
| BUG-S08 | Low | Sign-in answered faster for unknown emails, which could reveal who has an account. | An equal check is always done. | test_qa_security.py |
| BUG-S09 | Medium | A tiny Word file could unzip to gigabytes and exhaust the server. | Files that unzip to more than 50 MB are refused before opening. | test_qa_security.py |
| BUG-S10 | Low | With no AI key set, users saw server set-up instructions, including the setting name. | Friendly message; the detail goes to the server log only. | test_qa_security.py, test_chat.py |
| BUG-A07 | High | A slow download could show one person's profile after sign-out, or overwrite an edit made while loading. | Identity and age of the data are checked when the download arrives. | qa_regression_test.dart |
| BUG-A10 | Medium | Each chat message also sent age, marital status, mood answers, contraception and cycle details to the server, which the privacy page did not mention. | Only recent diary notes are sent, and only while the switch is on. | qa_regression_test.dart; TC-E14 |

## Closed after the audit
| Risk | How it was closed | Checked |
|---|---|---|
| Health data was not encrypted in the app's storage or in the server database | Both are encrypted (AES-256-GCM). The server key is set on the live server. | health_store_test.dart, test_encryption.py; the live server reported `"health_data_encryption": "on"` on 27 December 2026 |
| Passwords could be as short as 6 characters | New passwords need 8 or more. Older, shorter ones still work for signing in. | test_whitebox_paths.py; whitebox_paths_test.dart |
| App lock let the user in if the phone's secure storage was unavailable | It stays locked. "Forgot PIN?" is the way back in. | app_lock_test.dart |
| The wait after wrong PINs was forgotten when the app was closed | The count and the wait are saved on the phone. | app_lock_test.dart |
| Guess limits were kept in memory and reset when the server restarted | They are kept in the accounts database. | test_rate_limit_restart.py |
| An Android release built without the signing key silently used a test key | The build now stops and says what is missing. | The "Phone builds" workflow tries it on every change |

## Still open
| Risk | Level | Advice |
|---|---|---|
| No security risk from this list is still open. Other remaining risks are in Final_SQA_Report.md | – | – |
