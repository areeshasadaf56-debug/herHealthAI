# Play Console → Data safety — answers for Wellness Saheli

Use these answers for version 1.0.0 (`com.areesha.wellnesssaheli`). They match
the app code and the in-app Data & Privacy screen. Re-check this file whenever
a new SDK, permission, or backend flow is added.

---

## Section 1 — Data collection and security

| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | **Yes** |
| Is all of the user data collected by your app encrypted in transit? | **Yes** — all app/API traffic uses HTTPS; cleartext traffic is disabled in the Android manifest. |
| Does your app provide a way for users to request that their data be deleted? | **Yes** |
| In-app account deletion | **Yes** — Settings → Data & Privacy → Delete my account permanently |
| Account deletion URL | `https://areeshasadaf56.pythonanywhere.com/delete-account` |
| Does your app collect data from children? | **No** — the app is intended for ages 13+. |

## Section 2 — Data types

Mark each row as **Collected**, **Shared**, or neither. “Shared” means the data
leaves the app to a third party (Groq, or the email provider). Data sent only to
the Wellness Saheli server is *collected*, not *shared*.

| Play category | Data type | Collected? | Shared? | Optional? | Purpose | Notes |
|---|---|---|---|---|---|---|
| Personal info | Name | Yes | No | No | Account management | Shown in the app; stored in the account row. |
| Personal info | Email address | Yes | Yes (email provider) | No | Account management; app functionality | Used for sign-in and 6-digit verification / password-reset emails. |
| Personal info | User IDs | Yes | No | No | Account management | Server-generated account ID; used to key the synced profile. |
| Health and fitness | Health info | Yes | Yes (Groq) | Yes | App functionality | Profile, period dates, symptoms, moods, flow, PCOS/eligibility results. Reaches Groq only when typed into a chat, through past chats while AI memory is on (it starts on), or through the diary while diary access is on (it starts off). |
| Messages | Other in-app messages | Yes | Yes (Groq) | Yes | App functionality | Saheli AI messages; required to generate a reply. |
| Photos and videos | Photos | Yes | No | Yes | App functionality | Only if the user attaches an image to an AI message. Used for that one request and not stored. Only its file name reaches Groq. Tick "processed ephemerally". |
| Files and docs | Files and docs | Yes | Yes (Groq) | Yes | App functionality | PDF/Word/text attachments. The text in the file is sent to Groq. The file is not stored. |
| App activity | Other user-generated content | Yes | Yes (Groq) | Yes | App functionality | Diary entries and check-in answers. Reaches Groq through past chats while “AI remembers past conversations” is on (it starts on), and through the diary while “AI can read my diary” is on (it starts off). |
| Audio | Voice or sound recordings | No | No | — | — | Voice input uses the phone's speech-recognition service; the app receives text only and stores no audio. |
| Location | Approximate/precise location | No | No | — | — | Not requested. |
| Financial info | Any | No | No | — | — | No payments in the app. |
| Contacts | Contacts | No | No | — | — | Not requested. |
| Calendar | Calendar | No | No | — | — | Not requested. |
| Web browsing | Web browsing history | No | No | — | — | No browser. |
| App info and performance | Crash logs / diagnostics | No | No | — | — | No crash-reporting or analytics SDK. |
| Device or other IDs | Device or other IDs | No | No | — | — | No advertising ID; no analytics identifiers. |

### Purpose values to select in the form

- **Account management** — name, email, user ID.
- **App functionality** — health info, messages, photos, files, diary content.
- Do **not** select Advertising, Analytics, Personalisation, or Fraud prevention
  for any type.

### Handling notes

- All optional data types are only collected when the user chooses to enter or
  attach them.
- Health data is encrypted at rest, on the phone (`health_store.dart`) and in the
  server database (`docs/ENCRYPTION.md` in the server repository). Before
  publishing the privacy policy, which says so, check that the server's address
  still shows `"health_data_encryption": "on"`.
- Data is not sold.
- Data is not used for advertising.
- Data transfer to Groq happens only to generate an AI reply, and only for the
  content needed for that reply.
- Users can delete individual diary entries, AI memory, the synced profile, or
  the whole account in-app.

## Section 3 — Other declarations

| Question | Answer |
|---|---|
| Contains ads | **No** |
| Uses advertising ID | **No** |
| Target audience | **13+** (not designed for children) |
| News app | No |
| COVID-19 contact tracing | No |
| Government app | No |
| Financial features | No |
| Health features | Yes — educational cycle tracking, PCOS screening estimate, endometriosis information, contraception information. No diagnosis or treatment claims. |
| Data used to track users across apps/sites | **No** |
| Independent security review | No |

## Section 4 — Before you submit

1. Set `CONTACT_EMAIL` on the server, then open `https://areeshasadaf56.pythonanywhere.com/privacy` and
   `https://areeshasadaf56.pythonanywhere.com/delete-account` and check both show it.
2. Confirm the live backend is the version that includes `DELETE /account`.
3. Test the deletion flow end-to-end on a real account and confirm the account
   row, sessions, and profile row are gone.
4. Re-read the in-app Data & Privacy copy and this form side by side. They must
   not contradict each other.
