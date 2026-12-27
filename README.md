# 🌸 Wellness Saheli

> **Your personal women's health companion** — cycle tracking, PCOS detection, contraception guidance, endometriosis information, and an AI check-in, all in one privacy-first app.



---

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Documents](#documents)
- [Architecture](#architecture)
- [Tests](#tests)
- [License](#license)

---

## Overview

Wellness Saheli is a Flutter mobile app paired with a Python backend that helps women track their reproductive health, understand their cycle phases, screen for PCOS risk, explore contraception options, and check in with an AI wellness companion — all while keeping their data private and under their control.

The app is designed with South Asian users in mind, offering culturally sensitive language and locally relevant health guidance.

---

## Features

### 🩸 Cycle Tracking
- Log period start/end, mood, symptoms, and flow intensity
- Visual cycle dial showing current phase
- Fertility window and ovulation day predictions
- Detailed phase-by-phase educational content (Menstrual → Follicular → Ovulation → Luteal)
- Predictions that learn: after two logged cycles the next-period date uses her own average, with a ± range that narrows over time
- 10-second daily check-in on Home with a gentle streak ("5 of the last 7 days", never reset to zero)
- Reminders (Android/iOS): daily check-in, period heads-up 2 days ahead, fertile window, pill time, and a discreet mode that hides cycle words

### 🔬 PCOS Detection
- Symptom-based risk screening form
- ML-powered prediction via backend API
- Full result history with probability scores
- Informational guide on PCOS symptoms, causes, and management

### 🛡️ Contraception & Protection
- Browse all major contraception methods with detailed descriptions
- WHO Medical Eligibility Criteria (MEC) checker — enter your health conditions, get category ratings per method
- "I'm using this method" tracker
- Emergency contraception, effectiveness rates, and ARV interaction glossary

### 🤖 AI Wellness Companion (Saheli)
- Conversational AI check-in powered by your backend LLM
- Remembers past sessions (with user-controlled privacy toggle)
- Detects crisis signals and shows appropriate support resources
- Suggests relevant app sections (PCOS tab, Protection tab) based on conversation
- Chat history with session management

### 📓 Health Diary
- Free-text personal journal entries
- Mood and symptom tagging
- Unified health timeline combining cycle logs, PCOS results, eligibility checks, and diary entries
- Wellness check-in (stress slider + notes)

### 🔒 Privacy Controls
- Toggle AI memory on/off
- Toggle diary access for AI on/off
- Health data is encrypted on the phone and on the server. Once she accepts the data notice, a copy is saved to her account, so a lost phone loses nothing. A button in Data & Privacy deletes the server copy
- Chat messages sent to the AI companion are processed outside the app by an external AI service — the Data & Privacy screen states exactly what is shared and with whom

### 👤 Account & Data
- Email sign-up with a 6-digit email verification code before first sign-in
- Forgot-password flow that requires the emailed 6-digit code
- Consent checkbox at sign-up and a one-time AI disclosure dialog on first sign-in
- Delete the server copy of the data, or the whole account, from the Data & Privacy screen

### 🎗️ Endometriosis
- Information tab: what endometriosis is, common symptoms, and treatment overview
- Detection tab: a 10-question self-check scored on-device, saved to your health profile like any other entry

---

## Tech Stack

| Layer | Technology |
|---|---|
| App | Flutter 3.41.7 (Dart), Provider for state |
| Storage on the phone | SharedPreferences, with health data encrypted (`lib/services/health_store.dart`) |
| Server | Python, Flask, SQLite, in [herHealthAIserver](https://github.com/areeshasadaf56-debug/herHealthAIserver) |
| PCOS model | scikit-learn RandomForest, 540 records. A screening estimate, never a diagnosis |
| AI companion | Groq, called only from the server |
| Hosting | PythonAnywhere |

---

## Project Structure

| Folder | What it holds |
|---|---|
| `lib/screens/` | One file per screen |
| `lib/widgets/` | Shared parts of the interface |
| `lib/services/` | Server calls, sync, encryption, reminders, reports, safety checks |
| `lib/providers/` | Sign-in and cycle state |
| `lib/models/` | Health profile, daily logs, cycle maths |
| `lib/l10n/` | English and Urdu texts |
| `lib/config/` | Server address and privacy facts |
| `test/` | Automatic tests |
| `store/` | Everything for the Play Store listing |
| `docs/`, `QA_Documentation/` | Guides, and the test and audit reports |

---

## Getting Started

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.41.7.

```bash
git clone https://github.com/areeshasadaf56-debug/herHealthAI.git
cd herHealthAI
flutter pub get
flutter run -d chrome     # or a connected phone
```

The app uses the live server. To use a server on your own computer, start it as its README says and run:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080
```

No keys belong in this app. The AI, email and encryption keys are settings on the server.

**Phone builds:** every pull request builds an Android test app and an unsigned iPhone app on GitHub. The
signed Android app comes from **Actions → Build release artifacts**. See
[MOBILE_BUILDS.md](docs/MOBILE_BUILDS.md) and [RELEASE_SIGNING.md](docs/RELEASE_SIGNING.md).

**App icon:** `python tool/generate_app_icon.py` redraws the icon for every platform. It needs `Pillow` and
`numpy`.

---

## Tests

```bash
flutter analyze --no-fatal-infos
flutter test
```

GitHub runs both on every pull request.

---

## Architecture

```
Screens ── CycleProvider (sign-in, cycle)
   │
   └── Services ── encrypted storage on the phone
          │
          └── HTTPS ── Flask server ── encrypted SQLite
                          ├── PCOS model
                          ├── contraception rules
                          └── Groq (AI replies)
```

- **One health profile.** `HealthProfile` is shared by the chat, PCOS, Protection and Diary screens, so nothing is asked twice.
- **Works offline.** Changes are saved on the phone first and sent when there is a connection. Copies from two phones are combined.
- **She decides what the AI sees.** Past chats and diary entries are sent only while their switches are on. Diary access starts off; chat memory starts on.
- **Safety first.** Crisis words are checked on the phone and on the server, in English, Urdu, and Urdu in English letters.

---

## Documents

| Document | About |
|---|---|
| [PLAY_STORE_CHECKLIST.md](store/PLAY_STORE_CHECKLIST.md) | Steps to publish |
| [PREMIUM_PAYMENTS.md](docs/PREMIUM_PAYMENTS.md) | Free and Premium, and what real payments need |
| [Final_SQA_Report.md](QA_Documentation/Final_SQA_Report.md) | Test results and remaining risks |
| [requirements.md](requirements.md) | The September 2026 specification. Some parts are out of date |

---

## License

This project is for educational and personal use. All health information provided by the app is for informational purposes only and does not constitute medical advice. Always consult a qualified healthcare professional for medical decisions.

---

*Built with 💜 by Areesha — because women deserve better health tools.*