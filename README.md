# Screen Rest

Screen Rest is a lightweight, offline-first Flutter application designed to help reduce eye strain by reminding you to take regular screen breaks. It operates entirely on your device with no data collection or tracking.

## Features

* **Customizable Timers:** Set your preferred focus and rest durations.
* **Background Notifications:** The timer continues running and will notify you even if the app is closed.
* **Multi-Language Support:** Available in English, Spanish, French, Japanese, and Arabic.
* **Privacy-Focused:** 100% offline with zero analytics or telemetry.

## Getting Started

To build and run this project locally, ensure you have the [Flutter SDK](https://docs.flutter.dev/get-started/install) installed.

1. Clone the repository and navigate to the directory:
   ```bash
   git clone <your-repository-url>
   cd screen_rest
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

## Building an APK

To build a standalone APK for installation on your personal Android device, run the following command:

```bash
flutter build apk
```

The compiled output will be located at `build/app/outputs/flutter-apk/app-release.apk`. You can transfer this file to your Android device to install the application.

## Privacy Policy

For details on how the app handles your data, please review our [Privacy Policy](PRIVACY_POLICY.md).
