# CampusPermit — Android (Play Store) & iOS (App Store) Release Guide

Your Flutter project is already pre-configured with package/bundle ID **`com.campuspermit.app`**, Firebase Android (`android/app/google-services.json`), Firebase iOS (`ios/Runner/GoogleService-Info.plist`), and the live backend API:

```text
https://campus-permit-api-543957535650.asia-southeast1.run.app
```

---

## 1. One-Time Firebase Auth Setup (Before First Launch)

1. Open the **Firebase Console** for project **`emergent-aura-f3zd3`**:
   `https://console.firebase.google.com/project/emergent-aura-f3zd3/authentication/providers?utm_source=antigravity`
2. **Email/Password Provider (for Role + ID/Username + Password login)**:
   - Click **Add new provider → Email/Password** and toggle **Enable** → **Save**.
   - CampusPermit maps each role securely to Firebase Auth:
     - Student → `student.<registrationNumber>@campuspermit.app`
     - Faculty → `faculty.<loginId>@campuspermit.app`
     - HOD → `hod.<loginId>@campuspermit.app`
     - Principal → `principal.<username>@campuspermit.app`
     - Admin → `admin.<username>@campuspermit.app`
   - Passwords are **never** stored in Firestore — Firebase Auth manages hashing, salting, and token verification.
3. **Google Sign-In (already enabled)**:
   - For Android release builds on Google Play, add your **Play App Signing SHA-1 & SHA-256** fingerprints in **Project Settings → Your apps → CampusPermit Android → Add fingerprint**, then re-download `google-services.json` if prompted.

---

## 2. First Admin Setup

1. Launch the app on Android or iOS and tap **Sign in with Google** using **`neelaganeshd@gmail.com`**.
   - This automatically initializes your account as the first **Admin**.
2. Inside the **Admin** tab:
   - Add **Departments & Sections** (pre-seeded with `CSE`, `ECE`, `EEE`, `IT`, `MECH`, `CIVIL`).
   - Add the **Principal** (Name, Username, optional Email, and initial Password).
   - Add **HODs** (Reg No / Login ID, Name, Department, and initial Password).
   - Add **Faculty** (Reg No / Login ID, Name, Department, Assigned Section, and initial Password).
   - Add **Students** (or let students self-register via **New student? Register** on the login screen).
   - You can also add additional **Admin** username/password accounts and remove or reset passwords anytime.

---

## 3. Building for Google Play Store (Android `.aab`)

1. Generate an upload keystore (keep it safe — do **not** commit it to Git):
   ```bash
   keytool -genkey -v -keystore ~/campuspermit-upload.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `android/key.properties`:
   ```properties
   storePassword=<YOUR_STORE_PASSWORD>
   keyPassword=<YOUR_KEY_PASSWORD>
   keyAlias=upload
   storeFile=/absolute/path/to/campuspermit-upload.jks
   ```
3. Wire `key.properties` into `android/app/build.gradle.kts` (`signingConfigs.create("release")`).
4. Build the Play Store **App Bundle (`.aab`)**:
   ```bash
   cd campus_permit_app
   flutter pub get
   flutter build appbundle --release
   ```
   Output: `build/app/outputs/bundle/release/app-release.aab`
5. Upload `app-release.aab` to **Google Play Console** → Create App → Production / Internal Testing.

*(For quick sideload testing on an Android phone, run `flutter build apk --release` to get `build/app/outputs/flutter-apk/app-release.apk`.)*

---

## 4. Building for Apple App Store / TestFlight (iOS `.ipa`)

iOS builds require macOS with Xcode:
```bash
cd campus_permit_app
flutter pub get
cd ios && pod install && cd ..
open ios/Runner.xcworkspace
```
In Xcode, select your Apple Developer **Team**, verify Bundle Identifier **`com.campuspermit.app`**, then run:
```bash
flutter build ipa --release
```
Upload the `.ipa` via **Xcode Organizer** or **Transporter** to App Store Connect.

---

## 5. Customizing the Backend URL or Version

- Override API URL at build time:
  ```bash
  flutter build appbundle --release --dart-define=API_BASE_URL=https://your-custom-domain.cloud.run
  ```
- Bump app version in `pubspec.yaml` (`version: 1.0.1+2`) before each Play Store / App Store upload.
