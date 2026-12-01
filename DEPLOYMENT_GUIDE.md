# KreditApp — Play Store Deployment Guide

## STEP 1 — Generate Your Signing Keystore
Run this ONCE in your project root. Keep this file SAFE — you need it for every update.

```
keytool -genkey -v -keystore kreditapp-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias kreditapp
```

It will ask you:
- First and last name: Your name
- Organization unit: Your company or personal
- Organization: Same
- City: Your city (e.g. Kampala)
- State: Your state/region
- Country code: UG (for Uganda)
- Keystore password: Choose a strong password (SAVE IT)
- Key password: Choose a strong password (SAVE IT)

---

## STEP 2 — Create key.properties file
In your android/ folder, create a file called key.properties (NOT inside android/app)

```
storePassword=YOUR_KEYSTORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=kreditapp
storeFile=../kreditapp-release.jks
```

⚠️ NEVER commit key.properties or kreditapp-release.jks to Git.

---

## STEP 3 — Add to .gitignore
Add these lines to your .gitignore file:

```
*.jks
*.keystore
key.properties
```

---

## STEP 4 — Get SHA-1 for Google Sign-In (Release)
```
keytool -list -v -keystore kreditapp-release.jks -alias kreditapp
```

Copy the SHA-1 and add it to Firebase Console:
→ Firebase Console → Project Settings → Android app → Add fingerprint → Paste SHA-1 → Save
→ Download the new google-services.json → replace android/app/google-services.json

---

## STEP 5 — Build Release APK (for testing)
```
flutter build apk --release
```
APK location: build/app/outputs/flutter-apk/app-release.apk

Send this APK to colleagues for testing via WhatsApp or email.

---

## STEP 6 — Build App Bundle (for Play Store)
Play Store requires AAB format:
```
flutter build appbundle --release
```
Bundle location: build/app/outputs/bundle/release/app-release.aab

---

## STEP 7 — Create Play Store Listing

1. Go to play.google.com/console
2. Click "Create app"
3. Fill in:
   - App name: KreditApp
   - Default language: English
   - App or game: App
   - Free or paid: Free (freemium inside)
4. Click "Create app"

---

## STEP 8 — Fill Store Listing

### Short description (80 chars max):
Track customer credits, send WhatsApp receipts, works offline.

### Full description:
KreditApp helps shop owners in Uganda and East Africa manage customer credit easily.

✅ Add customers and track what they owe
✅ Record credits and payments instantly
✅ Send automatic WhatsApp receipts to customers
✅ Works completely OFFLINE — syncs when internet returns
✅ Dashboard with credit analytics
✅ Supports English and Tigrinya (ትግርኛ)
✅ Dark and Light theme
✅ Admin panel to manage multiple shop owners
✅ Free for first 1,000 transactions

Perfect for: grocery shops, small businesses, market vendors, and any shop owner who gives credit to regular customers.

### Category: Finance
### Content rating: Everyone

---

## STEP 9 — Upload Assets

### App Icon (already generated):
assets/images/app_icon_1024.png (1024x1024)

### Feature Graphic (already generated):
assets/images/feature_graphic.png (1024x500)

### Screenshots needed (take these on your phone):
1. Login screen
2. Dashboard with customers
3. Customer profile with transaction history
4. Add credit screen
5. WhatsApp receipt screen

On your phone: Settings → Display → Screenshot

---

## STEP 10 — Upload and Release

1. In Play Console → go to "Testing" → "Internal testing"
2. Click "Create new release"
3. Upload the app-release.aab file
4. Add release notes:
   - "Initial release — internal testing"
5. Click "Save" then "Review release" then "Start rollout"

---

## STEP 11 — Add Testers

1. In Play Console → Internal testing → Testers
2. Click "Create email list"
3. Add your colleagues' Gmail addresses
4. Share the opt-in link with them
5. They install from Play Store using that link

---

## STEP 12 — After Testing → Production

Once testing is complete:
1. Go to Production → Create new release
2. Upload the same AAB or a new one
3. Add release notes
4. Submit for review (Google reviews in 1-7 days)
5. After approval → goes live on Play Store

---

## Quick Commands Reference

```bash
# Debug build (for development)
flutter run

# Release APK (share with testers directly)
flutter build apk --release

# Release AAB (for Play Store)
flutter build appbundle --release

# Check for issues
flutter doctor
flutter analyze
```

---

## Files Already Created For You

✅ android/app/src/main/res/mipmap-*/ic_launcher.png (all sizes)
✅ android/app/src/main/res/mipmap-*/ic_launcher_round.png (all sizes)
✅ android/app/src/main/res/drawable/launch_background.xml (splash)
✅ android/app/src/main/res/values/styles.xml (splash theme)
✅ android/app/src/main/res/values/colors.xml (brand colors)
✅ android/app/src/main/AndroidManifest.xml (with WhatsApp queries)
✅ android/app/build.gradle (with release signing config)
✅ assets/images/app_icon_1024.png (Play Store icon)
✅ assets/images/feature_graphic.png (Play Store feature graphic)

## What You Still Need To Do

1. Run keytool to generate your keystore (Step 1)
2. Create key.properties (Step 2)
3. Add SHA-1 to Firebase (Step 4)
4. Run flutter build appbundle --release (Step 6)
5. Upload to Play Console (Step 10)
