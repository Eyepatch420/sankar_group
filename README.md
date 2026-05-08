# Flutter Task Manager App

A clean architecture Flutter application for managing tasks with Firebase integration.

## Features
- **Firebase Authentication**: Sign up, Login, Logout, and Password Reset.
- **Firestore Task CRUD**: Create, Read, Update, and Delete tasks.
- **REST API Quote**: Fetch daily motivational quotes from Quotable API.
- **Responsive UI**: Polished design with animations using `flutter_animate`.
- **Clean Architecture**: Organized into BLoCs, Models, Services, and Screens.

## Folder Structure
```
lib/
  main.dart
  app.dart
  bloc/      # Business logic (Auth, Task, Quote)
  models/    # Data models
  services/  # API and Firebase services
  screens/   # UI Screens (Auth, Home, Tasks, Profile)
  widgets/   # Reusable UI components
  utils/     # Constants and Theme
```

## Setup Instructions
1.  **Clone the repository**:
    ```bash
    git clone <repository-url>
    ```
2.  **Firebase Setup**:
    - Create a new Firebase project at [Firebase Console](https://console.firebase.google.com/).
    - Add an Android app with package name `com.example.sankar_group`.
    - Download `google-services.json` and place it in `android/app/`.
    - Enable **Email/Password** Authentication in Firebase Console.
    - Create a **Cloud Firestore** database.
3.  **Install dependencies**:
    ```bash
    flutter pub get
    ```
4.  **Run the app**:
    ```bash
    flutter run
    ```

## Requirements
- Flutter SDK: `^3.10.7`
- Android Studio / VS Code
- Firebase Project
