# Wellness Saheli — release and store package

| File | What it is |
|---|---|
| `privacy_policy.html` | Host this publicly; paste the URL into Play Console. Replace `{{CONTACT_EMAIL}}`. |
| `account_deletion.html` | Host this publicly; use it as the account-deletion URL. Replace `{{CONTACT_EMAIL}}`. |
| `PLAY_STORE_CHECKLIST.md` | Literal step-by-step launch path, including owner-only steps. |
| `listing.md` | App name, short/full description, release notes, Urdu listing, screenshot plan. |
| `data_safety.md` | Answers for Play Console → Data safety. |
| `graphics/app_icon_512.png` | 512×512 Play Store icon (no transparency). |
| `graphics/feature_graphic_1024x500.png` | 1024×500 feature graphic. |
| `screenshots/README.md` | How to capture the phone screenshots from the release build. |

Before submitting, replace every `{{CONTACT_EMAIL}}` and `{{YOUR_DOMAIN}}`
placeholder, host both HTML pages over HTTPS, deploy the current backend, and
test account deletion with a real test account.
