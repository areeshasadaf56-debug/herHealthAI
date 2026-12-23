# Signing the Android app with your own key

Android only installs an update if it is signed with the same key as the
app already on the phone. That key is a file (the *keystore*) plus a
password. Lose either and you can't update the app any more, so keep a
copy of both somewhere safe.

## You already have a key

Every APK on this repository's **Releases** page so far was signed with
the key made on 7 December 2026 (`CN=Areesha Sadaf, O=Wellness Saheli`).
GitHub holds it as four repository secrets, so **Actions → Build release
artifacts → Run workflow** gives you a properly signed app with nothing
else to set up. **Don't make a new key**: phones with the app installed
would refuse the update.

GitHub never shows a secret again after it is saved. So check that you
still have, on your own computer or in a password manager:

1. the keystore file (it ends in `.jks`), and
2. its password and alias.

To check that a keystore is the right one, run this and type its password:

```
keytool -list -v -keystore path\to\your-keystore.jks
```

The line `SHA256:` must start with `2F:54:E5:8A:01:93:30:51`.

**Don't use** the older `upload-keystore.jks` from 15 August 2026. It was
once saved in this public repository, so anyone can have a copy of it. No
released app uses it.

## Building a release on your own computer

Create `android/key.properties` (git ignores it) with these four lines:

```
storeFile=C:/path/to/your-keystore.jks
storePassword=your password
keyAlias=your alias
keyPassword=your password
```

Then run `flutter build apk --release`. If the file, one of the lines or
the keystore is missing, the build stops and says which. It no longer
uses the test key quietly.

To try the app on your own phone you don't need the key: `flutter run`.
The "Phone builds" workflow sets `ALLOW_DEBUG_SIGNING=true` because its
APK is only for testing. Never set that for an app you give to users.
