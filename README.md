# PulseHear

PulseHear is an assistive mobile system for Deaf and Hard of Hearing users. It detects important environmental sounds and converts them into clear visual alerts in the mobile app and, when available, Bluetooth wristband alerts through a Seeed Studio XIAO device.

The full system consists of:
- A Flutter mobile app
- A backend server for audio analysis and result generation
- Firebase for storing user information and restoring per-user settings
- XIAO firmware for the wearable / embedded side

## Features

- Real-time sound classification using YAMNet-based audio analysis
- Custom keyword detection
- Speech-to-Text transcription
- Text-to-Speech using Microsoft Azure Speech
- Emergency fire alerts with contact notification flow
- Bluetooth wristband integration with Seeed Studio XIAO
- Sound library preview
- Bilingual UI in Arabic and English

## Repository Structure

```text
pulsehearGP2DAY/
├── lib/                  # Flutter app source
├── android/              # Android project files
├── api/                  # Backend audio-analysis server
├── assets/               # App assets
├── integration_test/     # Integration tests
├── Testing/              # Project testing files
├── firestore.rules       # Firestore security rules
├── pubspec.yaml          # Flutter dependencies
└── README.md
```

## What Is Not Included in This Repository

Some files are intentionally **not committed** because they are sensitive, environment-specific, generated locally, or too large to include in GitHub.

You must provide these files yourself before the full system can run.

### Flutter / App Secrets

- `.env`
- Private API keys for:
  - Groq
  - Resend
  - Microsoft Azure Speech

### Firebase Files

- `lib/firebase_options.dart`
- `android/app/google-services.json`
- Any Firebase project-specific configuration files

### Backend Private Files

- `api/serviceAccountKey.json`

### Backend Audio Model Files

Place the following files inside `api/models/` before starting the backend:

- `yamnet.tflite`
- `yamnet_class_map.csv`
- Any extra label/config files required by your local backend implementation

### XIAO / PlatformIO Model Files

The embedded firmware also depends on locally generated model header files that are not committed to the repository. Place these files in the firmware include directory before building need to have these files added also the XIAOESP.cpp code:

- `audio_model.h`
- `model_params.h`

## Prerequisites

Before running PulseHear, install the following:

- Flutter SDK 3.10.8 or newer
- Dart SDK bundled with Flutter
- Android Studio + Android SDK
- PlatformIO extension in VS Code for XIAO firmware also add the XIAOESP.cpp code
- Python 3.10+ for the backend server
- A Firebase project with Authentication and Cloud Firestore enabled
- A physical Android device for testing BLE, microphone, notifications, and location features

## Quick Start

If you only want to run the Flutter app and inspect the codebase:

```bash
git clone <repo>
cd pulsehearGP2DAY
flutter pub get
```

Then create your own `.env`, configure Firebase, and run:

```bash
flutter run
```

## Full Setup

### 1. Clone the Repository

```bash
git clone <repo>
cd pulsehearGP2DAY
```

### 2. Install Flutter Dependencies

```bash
flutter pub get
```

### 3. Create the Environment File

Copy `.env.example` to `.env`:

```bash
cp .env.example .env
```

Then fill in your keys:

```env
GROQ_API_KEY=your_groq_api_key_here
RESEND_API_KEY=your_resend_api_key_here
RESEND_FROM_EMAIL=YourApp <alert@yourdomain.com>
AZURE_SPEECH_KEY=your_azure_speech_key_here
AZURE_SPEECH_REGION=uaenorth
```

### 4. Configure Firebase

This repository does not include Firebase config files. Generate your own using FlutterFire CLI.

Install FlutterFire CLI:

```bash
dart pub global activate flutterfire_cli
```

Log in:

```bash
firebase login
```

Configure from the project root:

```bash
flutterfire configure
```

This generates:
- `lib/firebase_options.dart`
- Firebase platform config such as `android/app/google-services.json`

Then make sure the following are enabled in Firebase Console:
- Authentication
- Cloud Firestore

If needed, deploy the rules from `firestore.rules`.

### 5. Set Up the Backend Server

The backend is used for audio analysis and returning results to the app.

Move into the `api/` directory:

```bash
cd api
python -m venv venv
```

Activate the virtual environment:

#### Windows PowerShell
```bash
venv\Scripts\Activate.ps1
```

#### Windows CMD
```bash
venv\Scripts\activate
```

#### macOS / Linux
```bash
source venv/bin/activate
```

Install dependencies:

```bash
pip install -r requirements.txt
```

Run the server:

```bash
python app.py
```

By default, the backend runs on:

```text
http://localhost:5000
```

If you run the backend on another machine, update the API base URL in the Flutter app accordingly.

### 6. Add Backend Model Files

Before starting the backend, ensure the following files exist inside `api/models/`:

- `yamnet.tflite`
- `yamnet_class_map.csv`

If your implementation also depends on:
- `yamnet_labels.txt`
- custom label files
- extra config files

place them in the same folder as required by your backend code.

### 7. Add Firebase Admin Key for Backend

If the backend uses Firebase Admin features, place your service account file here:

```text
api/serviceAccountKey.json
```

Do not commit this file to GitHub.

### 8. Set Up the XIAO Firmware

If you are using the wearable / embedded side of PulseHear, install PlatformIO in VS Code and open the firmware project folder.

Before building, make sure the following generated model files exist in the firmware include directory:

- `audio_model.h`
- `model_params.h`

These files are required for embedded inference on the XIAO device along with the also the XIAOESP.cpp code to run the code on the XIAO.

Then build and flash the firmware using PlatformIO.

### 9. Run the Flutter App

Return to the project root:

```bash
cd ..
flutter devices
flutter run
```

Use a physical Android device whenever possible.

When the app starts, grant:
- Microphone permission
- Bluetooth permission
- Notification permission
- Location permission

Without these permissions, important parts of the system may not function correctly.

### 10. Build Release APK

```bash
flutter build apk --release
```

The APK will be generated at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Minimal Evaluator Setup

If you are evaluating the project and do not want to configure the full stack, follow this minimum path:

1. Clone the repository
2. Run `flutter pub get`
3. Generate your own Firebase config
4. Add a valid `.env`
5. Connect a physical Android device
6. Run the app with `flutter run`

For full sound analysis, backend setup and required model files are also necessary.

## Troubleshooting

### `flutter pub get` fails

Make sure Flutter SDK is installed correctly and that Firebase configuration has been completed if the project depends on generated Firebase files.

### App crashes with dotenv error

You likely forgot to create `.env` from `.env.example`.

### Firebase plugins fail to initialize

Run:

```bash
flutterfire configure
```

This generates the required Firebase configuration files.

### No Sound Detection From Backend

Check that:
- the backend server is running
- the API URL in Flutter is correct
- `api/models/` contains the required YAMNet files

### BLE Device Not Found

Make sure:
- Bluetooth is enabled
- Location permission is granted
- the XIAO device is powered and advertising

### PlatformIO Build Fails

Check that the generated embedded model files exist:
- `audio_model.h`
- `model_params.h`

## Known Limitations

- The full project requires external services and API keys that are not included in the repository.
- Some features depend on a running backend server for audio analysis.
- BLE features are best tested on a physical Android device.
- Firebase setup must be recreated in each new environment.
- Model files for backend and embedded inference must be added manually.

## Useful Links

- [Flutter Documentation](https://docs.flutter.dev/)
- [FlutterFire CLI](https://firebase.flutter.dev/docs/cli)
- [Firebase Console](https://console.firebase.google.com/)
- [YAMNet on TensorFlow Hub](https://tfhub.dev/google/yamnet/1)
- [PlatformIO](https://platformio.org/)

## Running Tests

```bash
flutter test
flutter test integration_test/
```

Integration tests require a connected device.
