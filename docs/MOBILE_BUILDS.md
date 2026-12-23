# Running Wellness Saheli on Android and iPhone

The same Flutter code runs on Android phones and tablets, iPhones and
iPads, and the web. Every change pushed to GitHub is built for phones by
the **Phone builds (Android + iOS)** workflow
(`.github/workflows/mobile.yml`).

## Getting a build

1. Open the repository on GitHub, go to **Actions**, and click the latest
   **Phone builds (Android + iOS)** run with a green tick.
2. Scroll to **Artifacts** at the bottom of the run and download:
   - `android-apk`: the Android app (`wellness-saheli-test.apk` inside the zip).
   - `ios-unsigned-ipa`: the iPhone app, not yet signed.
   - `ios-simulator-app`: the app for the iOS Simulator on a Mac.

You can also start a run by hand: **Actions → Phone builds → Run workflow**.

## Android

**Install on your own phone (testing):** copy `wellness-saheli-test.apk`
to the phone, open it, and allow "Install unknown apps" when Android asks.
This APK is signed with a test key. It works on any Android 7.0 or newer
phone, but it can't go on the Play Store and can't update a Play Store
install.

**Play Store:** use the **Build release artifacts** workflow (`build.yml`).
It needs your upload key as four repository secrets (`KEYSTORE_BASE64`,
`KEYSTORE_PASSWORD`, `KEY_PASSWORD`, `KEY_ALIAS`) and produces the signed
`.aab` for Play Console plus a signed APK on a GitHub Release. See `RELEASE_SIGNING.md`. The store
checklist is in `store/PLAY_STORE_CHECKLIST.md`.

## iPhone and iPad

Apple only lets an app run on a real iPhone once it is signed with an
Apple certificate. The CI build proves the app compiles for iPhone, but
nobody can install the unsigned `.ipa` as it is. You have three ways to
get it onto a phone:

| What you want | What you need | Cost |
| --- | --- | --- |
| Try it in the iPhone Simulator | A Mac with Xcode. Unzip `ios-simulator-app`, start Simulator, drag `Runner.app` onto it. | Free |
| Install on your own iPhone | A Mac with Xcode, a free Apple ID, the phone on a USB cable. Run `flutter run --release` with the phone plugged in, then pick your Apple ID under Runner → Signing & Capabilities in Xcode. Free signing expires after 7 days. | Free |
| TestFlight testers or the App Store | An **Apple Developer Program** membership, an app record in App Store Connect with bundle id `com.areesha.wellnesssaheli`, then upload from Xcode (Product → Archive) or a CI signing service. | US$99 a year |

**Without a Mac:** a cloud service such as Codemagic, Bitrise or GitHub
Actions with signing secrets can sign and upload to TestFlight for you.
You still need the Apple Developer Program membership. To do it on GitHub
Actions, add your distribution certificate (`.p12`), its password, a
provisioning profile and an App Store Connect API key as repository
secrets; the iOS job can then run `flutter build ipa` instead of the
unsigned build.

Before the App Store, also have ready: the privacy policy URL
(`store/privacy_policy.html` hosted somewhere public), screenshots for a
6.7" and a 6.5" iPhone, and the App Privacy answers (the same facts as
the Play Store answers in `store/data_safety.md`).

## What is already set up

- **App name and icon:** "Wellness Saheli" with the lotus icon on both
  platforms, and an ivory launch screen with the lotus mark.
- **App id:** `com.areesha.wellnesssaheli` on Android and iOS.
- **Minimum versions:** Android 7.0 (API 24), iOS 13.
- **Permissions**, each asked only when the feature is used:
  - Microphone and speech recognition: speak-to-type in the AI check-in.
  - Notifications: cycle, daily log and pill reminders.
  - Fingerprint / Face ID: app lock.
  - Photo library (iOS): attaching a photo to a chat message.
- **Languages:** English and Urdu (right-to-left) on both platforms.
- **Screen sizes:** phones get the bottom tab bar; tablets and phones
  turned sideways get the side navigation, with content kept to a
  readable width. `test/device_sizes_test.dart` lays out every main
  screen on small and large phones, landscape and iPad sizes, at normal
  and large text, and in Urdu, and fails on any overflow.

## Backend address

The app talks to `https://areeshasadaf56.pythonanywhere.com`. To point a
build at another server, add
`--dart-define=API_BASE_URL=https://your-server` to the build command.
Phones refuse plain `http://` addresses, so the server must use HTTPS.
