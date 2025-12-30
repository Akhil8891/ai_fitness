# AI Fitness

AI Fitness is a mobile application built with Flutter that leverages computer vision and AI to provide personalized fitness tracking and guidance. It aims to make fitness more accessible, engaging, and effective through real-time form analysis and interactive workout modules.

## 🌟 Key Features

*   **AI Pose Detection:** Analyze workout form in real-time using your device's camera with Google ML Kit. Get feedback on posture and movement for exercises.
*   **Video Tutorials:** A library of curated videos to guide users through proper exercise techniques.
*   **User Authentication:** Secure sign-up and login system using Firebase.
*   **Progress Tracking:** View daily activity stats like steps taken and calories burned.
*   **Modern UI:** A sleek, dark-themed interface with immersive live wallpaper backgrounds.

## 🚀 Getting Started

### Prerequisites

*   **Flutter SDK:** Make sure you have the Flutter SDK installed. [Install Flutter](https://docs.flutter.dev/get-started/install)
*   **Android Studio / VS Code:** With Flutter and Dart plugins.
*   **Firebase Account:** For authentication and database features.
*   **Google ML Kit:** The necessary dependencies are already included in `pubspec.yaml`.
*   **Android Device/Emulator:** AI features are designed for Android/iOS.

### Project Setup

1.  **Clone the Repository:**
    ```bash
    git clone <https://github.com/Akhil8891/ai_fitness.git>
    cd ai_fitness
    ```

2.  **Install Dependencies:**
    Run the following command in your project's root directory:
    ```bash
    flutter pub get
    ```

3.  **Firebase Setup:**
    *   Create a Firebase project in the [Firebase Console](https://console.firebase.google.com/).
    *   Add an Android app to your Firebase project.
    *   Download the `google-services.json` file and place it in `android/app/` directory of your project.
    *   **Crucially, run `flutterfire configure` from your terminal in the project's root directory.** This command automatically generates `lib/firebase_options.dart` and configures your project correctly.

4.  **Android Specifics:**
    *   Ensure `minSdkVersion` in `android/app/build.gradle` is set to **23 or higher**.
    *   Make sure `multiDexEnabled true` is set in `android/app/build.gradle`.
    *   The `AndroidManifest.xml` should include `CAMERA`, `INTERNET`, and `RECORD_AUDIO` permissions, along with the ML Kit dependency meta-data.

5.  **Local Assets:**
    *   Create an `assets` folder in the root of your project (`ai_fitness/assets/`).
    *   Place your video file `hulk_gym.mp4` inside this folder.
    *   Ensure `assets/hulk_gym.mp4` is listed in your `pubspec.yaml` file under the `flutter: assets:` section.

## ▶️ Running the Application

### Run on Emulator or Device

To run the application, connect an Android device or start an Android emulator.

1.  **Run the app:**
    ```bash
    flutter run
    ```
    *   You might be prompted to select a device if multiple are available.

### Important Notes for ML Kit Features:

*   The **AI Pose Detection** feature **only works on Android and iOS devices**. It will not function on Web or Windows.
*   If you run on an unsupported platform, the app will gracefully handle the situation by disabling or showing a message for the AI-related feature.

## 📂 Project Structure
