
# RideWise Frontend 🚗🌱

![RideWise Logo](assets/images/icon.png)

**A modern, eco-friendly ride booking app built with Flutter.**

---

## ✨ Features

- **Multi-platform:** Android, iOS, Web, macOS, Windows, Linux
- **Beautiful Dark UI:** Custom theme and fonts for a premium look
- **Firebase Integration:** Auth, Firestore, and real-time updates
- **Google Maps:** Live map, address search, route visualization
- **Ride Booking Flow:**
	- Keyword search for pickup/destination
	- Fare estimation by ride type
	- Human-readable address names
	- Confirmation and tracking screens
- **Abuse Detection (Demo):** Toggleable speech-to-text overlay for safety
- **Eco Summary:** See pooled kilometers, eco points, and CO₂ saved after each ride
- **Payments:** Demo payment flow and history
- **Profile & Stats:** Rider and driver stats update automatically

---

## 📸 Screenshots


<div align="center">
	<img src="assets/images/icon.png" width="120" alt="App Icon" />
</div>

### Booking a Ride
<img src="attachments/1.png" width="400" alt="New Ride UI" />

### Ride Confirmation
<img src="attachments/2.png" width="400" alt="Ride Confirmed UI" />

### Safety & Abuse Detection
<img src="attachments/3.png" width="400" alt="Safety Settings UI" />

### Driver & Confirmation
<img src="attachments/4.png" width="400" alt="Driver Card UI" />

### Face Confirmation (Web Fallback)
<img src="attachments/6.png" width="400" alt="Face Confirmation UI" />

---

---

## 🚀 Quick Start

```powershell
flutter doctor
flutter pub get
flutter run -d chrome   # or android/ios/windows/macos/linux
```

---

## ⚙️ Environment Setup

- **Android:** Add your Google Maps API key in `android/app/src/main/AndroidManifest.xml`
- **iOS/macOS:** Set `GMSApiKey` in `AppDelegate`/`Info.plist`
- **Web:** Ensure Maps JS API is allowed for your origin

**Permissions:**
- Android: Microphone & location permissions in `AndroidManifest.xml`
- iOS: `NSMicrophoneUsageDescription`, `NSLocationWhenInUseUsageDescription` in `Info.plist`

---

## 🛠️ Packages Used

`google_maps_flutter`, `geocoding`, `speech_to_text`, `firebase_core`, `firebase_auth`, `cloud_firestore`

---

## 🔥 Firebase Setup

Pre-configured for Android/iOS/Web/macOS in [`firebase_options.dart`](lib/core/firebase/firebase_options.dart).

To enable Windows/Linux:
```powershell
dart pub global activate flutterfire_cli
flutterfire configure
```

---

## 📂 Project Structure

- `lib/main.dart`: App entry; routes user based on auth state
- `lib/features/auth`: Sign up, login, splash
- `lib/features/home`: Home map, profile
- `lib/features/find_ride`: Create/book/confirm/track ride
	- `create_ride_page.dart`: Search, geocoding, fare estimate
	- `ride_confirmed_page.dart`: Markers, confirmation
	- `ride_tracking_page.dart`: Route line, abuse detection toggle
	- `summary_page.dart`: Eco summary, stats update
- `lib/payments`: Payments and history
- `lib/core`: Theme, utils, Firebase options

---

## 🏃 Common Commands

```powershell
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

---

## 🧩 Troubleshooting

- **Google Maps blank screen:** Check API key and billing
- **Firebase errors:** Check `google-services.json` / `GoogleService-Info.plist` and rules
- **Web CORS:** Configure Firebase hosting or run with `flutter run -d chrome`
- **Speech-to-text (Web):** Chrome requires HTTPS or localhost for mic access
- **Geocoding:** Ensure network access; consider Google Places Autocomplete for better UX
- **Driver stats:** Driver profile updates when `driverId` is set before ride completion

---

## 📜 License

MIT
