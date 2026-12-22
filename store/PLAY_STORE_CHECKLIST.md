# Wellness Saheli — Play Store launch checklist

This is the literal, step-by-step path from the current build to a published
Android app. Anything marked **OWNER** needs your account, your money, or your
decision; everything else is already done in the project.

---

## 0. One-time facts you need

| Item | Value |
|---|---|
| App name | Wellness Saheli |
| Android package (application ID) | `com.areesha.wellnesssaheli` |
| Version | `1.0.0` (versionCode `1`) |
| Minimum Android | Whatever Flutter's current default is (Android 5.0 / API 21+) |
| Release AAB | `build/app/outputs/bundle/release/app-release.aab` |
| Release APK (for testing) | `build/app/outputs/flutter-apk/app-release.apk` |
| Upload key | `android/keystores/wellness-saheli-upload.jks` (alias `upload`) |
| Key backup | `C:\Users\Areesha\OneDrive\Desktop\WellnessSaheli-release\` |
| Privacy policy | `store/privacy_policy.html` |
| Account deletion page | `store/account_deletion.html` |
| Listing copy | `store/listing.md` |
| Data safety answers | `store/data_safety.md` |

**Never commit** `android/key.properties`, the `.jks` file, or the credentials
text file. They are already excluded by `.gitignore`. Keep the OneDrive backup;
without that exact key you cannot publish updates to the same listing.

---

## 1. OWNER: finish the public web pages

Google requires two public HTTPS pages before you can publish:

1. a privacy policy URL, and
2. an account-deletion URL.

1. Open `store/privacy_policy.html` and `store/account_deletion.html`.
2. Replace every `{{CONTACT_EMAIL}}` with a mailbox you actually read.
3. Host both files somewhere public. The simplest free option is GitHub Pages:
   - Create a **public** GitHub repository (for example `wellness-saheli-legal`).
   - Upload the two HTML files.
   - Settings → Pages → Source: “Deploy from a branch” → branch `main`,
     folder `/ (root)` → Save.
   - Wait for the green “Your site is live” message.
   - Your URLs will look like
     `https://YOURNAME.github.io/wellness-saheli-legal/privacy_policy.html`
     and `.../account_deletion.html`.
4. Open both URLs in a private browser window and confirm they load without
   signing in.

Netlify Drop (`app.netlify.com/drop`) is an equally valid alternative: drag the
two files in, and it gives you a public URL.

---

## 2. OWNER: deploy the current backend

The app talks to `https://areeshasadaf56.pythonanywhere.com`. The live server
must run the same code as this project, or account deletion and the retrained
PCOS model will not work.

1. Sign in to PythonAnywhere.
2. Upload/replace these files in the project folder:
   - `main_flask.py` (now includes `DELETE /account`)
   - `auth_utils.py`
   - `health_profile_api.py`
   - `chat_api.py`
   - `app_deployment/pcos_app_model.joblib`
   - `app_deployment/pcos_app_scaler.joblib`
   - `app_deployment/model_metadata.json`
   - `app_deployment/all_model_metrics.json` (if present)
3. In a PythonAnywhere Bash console:
   ```bash
   cd ~/your-project-folder
   pip install --user -r requirements.txt
   ```
4. Confirm `GROQ_API_KEY` is set in the WSGI file or `.env`. Never put it in the
   app or the repository.
5. Click **Reload** on the Web tab.
6. Test:
   ```bash
   curl https://areeshasadaf56.pythonanywhere.com/
   ```
   should return the health-check JSON.
7. Sign in to the app, then use Settings → Data & Privacy → delete a test
   account, and confirm it is gone.

---

## 3. Build the release files (already scripted)

From `C:\dev\reproductive-health app\wellness_saheli`:

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release
flutter build apk --release
```

Expected output:

- `build\app\outputs\bundle\release\app-release.aab` — upload this to Play.
- `build\app\outputs\flutter-apk\app-release.apk` — install this on a phone to
  test.

Verify the signature before uploading:

```powershell
keytool -printcert -jarfile build\app\outputs\bundle\release\app-release.aab
```

The certificate should show your name, not `CN=Android Debug`. The build stops
with an explanation if your key is missing; see `docs/RELEASE_SIGNING.md`.

---

## 4. OWNER: create the Play Console account

1. Go to `play.google.com/console`.
2. Pay the one-time **US$25** developer registration fee.
3. Complete identity verification (government ID and address). This can take a
   few days.
4. If this is a **new personal developer account**, Google currently requires a
   closed test with **at least 12 testers for 14 continuous days** before you can
   apply for production. Plan for that delay. Organisation accounts may differ;
   Play Console will show the exact requirement for your account.

---

## 5. Create the app and fill the listing

1. Play Console → **Create app**.
2. App name: `Wellness Saheli`.
3. Default language: **English (United States)**.
4. App or game: **App**. Free or paid: **Free**.
5. Accept the developer programme policies and US export declarations.
6. Go to **Grow → Store presence → Main store listing** and paste the copy from
   `store/listing.md`.
7. Upload graphics:
   - App icon 512×512 → `store/graphics/app_icon_512.png`
   - Feature graphic 1024×500 → `store/graphics/feature_graphic_1024x500.png`
   - Phone screenshots (2–8) → capture from the release build; see the plan in
     `store/listing.md`.
8. Add Urdu as an additional listing language and paste the Urdu copy.

---

## 6. Complete the policy declarations

Work through **Policy → App content**. Answers:

| Section | Answer |
|---|---|
| Privacy policy | Paste your public privacy-policy URL |
| App access | **All functionality is restricted** — provide a working test account email + password for reviewers. Reviewers must be able to sign in. |
| Ads | **No ads** |
| Content rating | Complete the questionnaire honestly. Expect **Teen / 13+** because the app discusses health, contraception, and mental health. It contains no violence, gambling, or sexual content. |
| Target audience | **13+**; do not select an age group under 13. |
| News app | No |
| COVID-19 apps | No |
| Data safety | Use `store/data_safety.md` |
| Government apps | No |
| Financial features | No |
| Health apps | Declare the health features truthfully: tracking, education, screening estimate. Do not claim diagnosis or treatment. |
| Account deletion | Provide `https://{{YOUR_DOMAIN}}/account_deletion.html` |

Also complete:

- **App signing:** let Google Play App Signing manage the app-signing key; the
  `.jks` in this project is your **upload key**. Keep it safe.
- **Countries/regions:** choose where the app may be distributed.
- **Devices:** phones and tablets (the layout is responsive).

---

## 7. Test before production

1. **Internal testing** (fastest):
   - Release → Testing → Internal testing → Create new release.
   - Upload `app-release.aab`.
   - Add your own email as a tester.
   - Install from the opt-in link on a real Android phone.
2. Test these flows on the phone:
   - Sign up → verify email → sign in.
   - Add a period, symptom, and mood; check the calendar.
   - Run the PCOS screening and read the result card.
   - Open the endometriosis and contraception guides.
   - Send an AI message (with and without the diary toggle).
   - Switch the app to Urdu and confirm every screen is right-to-left.
   - Settings → Data & Privacy → delete diary, clear AI memory, delete server
     data, and delete the account.
3. Fix anything the **Pre-launch report** flags (crashes, accessibility,
   layout). Play runs the app automatically on several devices.
4. Move to **Closed testing** if your account requires the 12-tester / 14-day
   rule. Keep the testers active for the full period.
5. Apply for **Production**, roll out to a small percentage first (for example
   10%), watch the crash-free rate, then increase.

---

## 8. Every future update

1. Change `version:` in `pubspec.yaml`, for example `1.0.1+2`. The number after
   `+` must increase for every upload.
2. Rebuild the AAB.
3. Play Console → Production → Create new release → upload.
4. Add release notes.
5. Roll out.

You do **not** create a new app listing for updates. Use the same listing and
the same upload key.

---

## 9. Common reasons health apps get rejected

- **Claims of diagnosis or cure.** Never describe the PCOS check as a diagnosis;
  the current copy says “estimate” and “screening aid”. Keep it that way.
- **Missing account-deletion path.** This build has one; keep it working.
- **Privacy policy that does not match the app.** The in-app Data & Privacy
  screen, the hosted policy, and the Data safety form must agree. Re-read all
  three after any data-flow change.
- **No test account for reviewers.** If reviewers cannot sign in, the app is
  rejected. Provide credentials in App access.
- **Broken links** in the listing or policy.
- **Sensitive permissions without disclosure.** The app requests microphone and
  internet only. Microphone use is optional and explained.
- **Target API level too low.** Play Console will tell you the current minimum;
  update Flutter/Android Gradle if it complains.
- **16 KB page-size warning.** Newer Play requirements ask for 16 KB memory-page
  support; check the pre-launch report. Current Flutter stable builds support it.

---

## 10. Honest status of the “95% PCOS accuracy” goal

The deployed model was retrained and measured with repeated stratified
cross-validation on the 540-row public dataset:

- Accuracy: **91.3%** (mean of repeated 5-fold CV, ±2.5)
- F1: **0.865**
- ROC-AUC: **0.954**
- Held-out sanity check: **92.6%**

The training pipeline includes an explicit quality gate for 95%. It reports
`achieved: false` on this dataset. The app therefore shows the real development
accuracy, not a 95% claim. Reaching 95% honestly requires a larger or better
dataset (more rows, verified labels, or the unused clinical columns such as FSH,
LH, AMH, TSH, and waist/hip ratio). See `pcos_ml_project/MODEL_CARD.md` for the
dataset-swap steps.

---

## 11. What is already done in this repository

- Release signing key generated and backed up; Gradle reads `android/key.properties`.
- Launcher icons (legacy + adaptive + round) generated from the brand assets.
- `MainActivity` moved to `com.areesha.wellnesssaheli`.
- Manifest hardened: `allowBackup=false`, cleartext disabled, RTL enabled,
  locale config for English + Urdu, Android 13 back-navigation callback.
- English + Urdu string resources; app name localises on the launcher.
- Full in-app Urdu translation, including dynamic result strings.
- PCOS guide, endometriosis guide, and contraception content expanded.
- Account deletion added end-to-end (app + `DELETE /account`).
- Privacy copy corrected so the Terms screen no longer contradicts the privacy
  screen.
- 97 automated tests passing; `flutter analyze` clean.
- Store copy, privacy policy, account-deletion page, data-safety answers, and
  this checklist.
