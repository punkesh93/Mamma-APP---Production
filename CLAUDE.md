# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Development Setup

### Environment Setup
- Flutter SDK >= 3.0.0
- Dart SDK >= 3.0.0
- Dependencies managed via pubspec.yaml

### Common Commands

#### Getting Dependencies
```bash
flutter pub get
```

#### Running the App
```bash
flutter run
```

#### Running Specific Devices
```bash
flutter run -d chrome    # Web
flutter run -d android   # Android emulator/device
flutter run -d windows   # Windows desktop
flutter run -d macos     # macOS desktop
```

#### Code Analysis
```bash
flutter analyze
```

#### Running Specific Tests
```bash
flutter test test/filename_test.dart
flutter test test/                    # Run all tests
```

#### Generating Assets
```bash
flutter pub run flutter_launcher_icons:main  # Regenerate app icons
flutter pub run flutter_dotenv:load     # Load environment variables
```

#### Code Formatting
```bash
dart format lib/
```

## Project Structure

### Core Architecture
- **lib/** - Main Dart application code
  - **lib/core/** - Core services, constants, and shared utilities
    - **lib/core/constants/** - App-wide constants (colors, themes, components)
    - **lib/core/services/** - Business logic services (auth, firestore, razorpay, etc.)
  - **lib/models/** - Data models (User, HealthMetrics, etc.)
  - **lib/providers/** - State management providers (ThemeProvider, AuthProvider, TrackerProvider)
  - **lib/screens/** - UI screens organized by feature
    - Feature-based organization: home_tab.dart, profile_tab.dart, doctor_tab.dart, etc.
    - Nested screens: tracker/ subdirectory for tracker-related screens
    - Chat screens in chat/ subdirectory
  - **lib/models/** - Data models (UserModel, HealthMetricsModel)
  - **lib/providers/** - State management providers using Provider package
  - **lib/core/constants/** - App-wide constants (colors, themes, components)
  - **lib/core/services/** - Service layer (AuthService, FirestoreService, RazorpayService, etc.)

### Key Architectural Patterns
- **State Management**: Provider package for state management
- **Routing** - go_router for navigation (imported as go_router)
- **State Management Pattern** - Provider package for state management
- **Firebase Integration** - Firebase Core, Auth, Firestore, and Messaging integrated
- **Service Layer** - Services separated in lib/core/services/ (AuthService, FirestoreService, RazorpayService, NotificationService, SubscriptionService)
- **State Management** - Provider package used throughout (ThemeProvider, AuthProvider, TrackerProvider)
- **Routing** - go_router for navigation (imported as go_router)
- **Constants** - Centralized constants in lib/core/constants/ (app_colors.dart, app_theme.dart, app_components.dart)
- **Models** - Data models in lib/models/ (UserModel, HealthMetricsModel)
- **Providers** - State management providers in lib/providers/ (ThemeProvider, AuthProvider, TrackerProvider)

### Key Packages
- **State Management**: provider
- **Navigation**: go_router
- **Firebase**: firebase_core, firebase_auth, cloud_firestore, firebase_messaging
- **UI Enhancements**: google_fonts, google_fonts, flutter_animate, lottie, flutter_svg, flutter_animate, flutter_form_builder, form_builder_validators
- **Utilities**: flutter_dotenv, shared_preferences, share_plus, url_launcher, font_awesome_flutter, cached_network_image, intl, image_picker, font_awesome_flutter, share_plus, shimmer, speech_to_text, razorpay_flutter
- **UI Libraries**: cupertino_icons, google_fonts, flutter_svg, flutter_animate, lottie, flutter_svg, flutter_animate, flutter_form_builder, form_builder_validators, flutter_markdown, cached_network_image, intl

### Common Development Tasks
- **Running the App**: `flutter run` or `flutter run -d <device>`
- **Getting Dependencies**: `flutter pub get`
- **Running Specific Tests**: `flutter test test/filename_test.dart`
- **Code Formatting** - `dart format lib/`
- **Regenerating Icons** - `flutter pub run flutter_launcher_icons:main`
- **Loading Environment Variables** - `flutter pub run flutter_dotenv:load`
