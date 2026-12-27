# Store screenshots

Six screens in English (`en/`) and the same six in Urdu (`ur/`), 1170 × 2280 PNG:

| File | Screen |
|---|---|
| `01-home.png` | Home |
| `02-cycle.png` | Cycle tracker |
| `03-endometriosis.png` | Endometriosis guide |
| `04-contraception.png` | Contraception methods |
| `05-diary.png` | Diary |
| `06-learn.png` | Learn |

They were taken on 27 December 2026 from the web build of the app, with a
made-up account. If the Android app looks different on your phone, replace them
using the steps below. Play Console needs at least 2 and allows up to 8.

## Capture from a real Android phone

1. On the phone: Settings → About phone → tap **Build number** 7 times to unlock
   Developer options.
2. Settings → Developer options → enable **USB debugging**.
3. Connect the phone by USB. On the phone, allow the computer's debugging key.
4. On the computer, confirm the phone is visible:

   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices
   ```

5. Install the release APK (the one in `build\app\outputs\flutter-apk\`):

   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r "build\app\outputs\flutter-apk\app-release.apk"
   ```

6. Hide the status bar for a clean image:

   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" shell settings put global policy_control immersive.full=*
   ```

7. Open each screen, then capture:

   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" exec-out screencap -p > "store\screenshots\en\01-home.png"
   ```

8. Restore the status bar when finished:

   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" shell settings put global policy_control null
   ```

## Capture from an Android emulator

```powershell
flutter emulators --create --name pixel_phone
flutter emulators --launch pixel_phone
flutter install --release -d emulator-5554
```

Then use the same `adb exec-out screencap -p` commands. Set the emulator to a
1080 × 1920 phone profile for consistent images.

## Rules

- Use a real account with realistic (not real patient) data.
- Remove notifications, personal names, email addresses, and anything that could
  identify a person.
- Keep the same language across the first set; make the Urdu set separate.
- No device-frame marketing borders are required; raw screenshots are accepted.
- Check every image opens correctly and is at least 320 px on the short side.
