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
| Minimum Android | 7.0 (API 24) |
| Release AAB | `build/app/outputs/bundle/release/app-release.aab` |
| Release APK (for testing) | `build/app/outputs/flutter-apk/app-release.apk` |
| Upload key | The December 2026 key, see `docs/RELEASE_SIGNING.md`. Never the August one |
| Privacy policy | <https://areeshasadaf56.pythonanywhere.com/privacy> |
| Account deletion page | <https://areeshasadaf56.pythonanywhere.com/delete-account> |
| Listing copy | `store/listing.md` |
| Data safety answers | `store/data_safety.md` |

**Never commit** `android/key.properties` or the `.jks` file. Keep a private backup of
the key and its password: without them you cannot publish updates.

---

## 1. OWNER: put a contact address on the public pages

The server already hosts both pages Google needs. On PythonAnywhere add this to the
WSGI configuration file, above `from main_flask import app`, and press **Reload**:

```python
os.environ["CONTACT_EMAIL"] = "the app's email address"
```

Open both pages in a private browser window and check the address shows.

---

## 2. OWNER: update the live server

```bash
cd ~/herHealthAIserver && git pull && touch /var/www/areeshasadaf56_pythonanywhere_com_wsgi.py
```

The server's address should then show `"status": "ok"`,
`"health_data_encryption": "on"` and `"email_service": "brevo"`.

---

## 3. Get the signed app files

GitHub → **Actions → Build release artifacts → Run workflow**. When it has a green
tick, open the run and download `release-appbundle`. The `.aab` inside is what Google
Play wants. The same run also publishes an `.apk` on the Releases page for testing.

---

## 4. OWNER: create the Play Console account

**Choose the account type first.** Google says developers of "Health apps, such as
Medical apps" must register as an **Organization**
([Play Console requirements](https://support.google.com/googleplay/android-developer/answer/10788890)).
The PCOS and endometriosis checks probably make this app one of those. An organisation
account needs a registered business and a free D-U-N-S number, which can take up to
30 days. If you have neither, ask Play Console support before you pay.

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
   - Phone screenshots (2–8) → `store/screenshots/en/` and `store/screenshots/ur/`
8. Add Urdu as an additional listing language and paste the Urdu copy.

---

## 6. Complete the policy declarations

Work through **Policy → App content**. Answers:

| Section | Answer |
|---|---|
| Privacy policy | `https://areeshasadaf56.pythonanywhere.com/privacy` |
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
| Account deletion | Provide `https://areeshasadaf56.pythonanywhere.com/delete-account` |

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

## 10. PCOS accuracy

Do not claim 95%. On the held-out part of the 540-record dataset the live model gets
about 90% right and finds about 83% of the PCOS cases. The data comes from one source
in one region, so call it a screening estimate, never a diagnosis.
