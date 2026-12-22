# Encrypted health data on the phone

`lib/services/health_store.dart` wraps SharedPreferences and encrypts the
health data in it with AES-256-GCM: period dates, daily logs, the cached
profile and diary, weekly insights, reminder settings, PCOS notes and the
user's name. The key is made on the phone and kept in the Android Keystore
/ iOS Keychain.

- **Adding a new key that holds health data:** add it to `_healthKeys` (or
  `_healthKeyPrefixes`) and read and write it through `HealthStore`, never
  through `SharedPreferences` directly.
- **Data from older versions** is encrypted the first time the app opens.
- **If the phone's secure storage fails,** the app keeps working and saves
  plain text until it is available again. Values it can't open are set
  aside under `locked:<key>` and brought back when the key returns.
- **If the key is gone for good,** the profile and period dates come back
  from the server after signing in. Symptoms, moods and flow are only on
  the phone, so those are lost.
- **Going back to an older version of the app** doesn't work: it can't
  read the encrypted values.

Not covered: the text of reminders that are already scheduled is kept by
the notifications plugin in its own file, and the web version keeps its
key in the same browser as the data, so there it protects little.

The server side is described in `docs/ENCRYPTION.md` in the server
repository.
