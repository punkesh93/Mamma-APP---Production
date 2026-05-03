# CLAUDE.md

## Project: Prega AI — Mother & Baby Health Buddy
Flutter app (Android/iOS/Web) for pregnancy tracking, AI chat, nutrition, wellness.

## Tech Stack
- Flutter >= 3.0.0 / Dart >= 3.0.0
- Firebase: Auth, Firestore, Messaging
- State: Provider (AuthProvider, ThemeProvider, TrackerProvider, NutritionProvider)
- Routing: go_router
- Payments: Razorpay
- AI Chat: http package calling external API
- Notifications: flutter_local_notifications + workmanager

## Project Structure
lib/
├── core/
│   ├── constants/     # app_colors.dart, app_theme.dart, app_components.dart, baby_data.dart
│   ├── services/      # AuthService, FirestoreService, RazorpayService, NotificationService, SubscriptionService
│   └── widgets/       # Shared widgets e.g. nutrient_progress_bar.dart
├── models/            # UserModel, HealthMetricsModel, MealModel
├── providers/         # AuthProvider, ThemeProvider, TrackerProvider, NutritionProvider
└── screens/
├── home_tab.dart
├── wellness_tab.dart
├── nutrition_tab.dart
├── journey_tab.dart
├── doctor_tab.dart
├── profile_tab.dart
├── chat/          # ai_chat_screen.dart
├── tracker/       # maternal_tracker_screen.dart, tracker_history_screen.dart
├── partner/       # partner_dashboard_tab.dart, partner_code_entry_screen.dart
├── profile/       # insights_screen.dart
└── admin/         # admin_dashboard_screen.dart

## Common Commands
- `flutter pub get` — install dependencies
- `flutter analyze` — check for errors
- `dart format lib/` — format code
- `flutter test` — run tests
- `flutter build apk` — build Android APK
- `flutter build web` — build web

## Key Rules for Claude Code
- Always run `flutter analyze` after making changes
- Never modify firebase_options.dart manually
- .env file holds API keys — never hardcode secrets
- Use Provider pattern for all state, never setState in screens
- Use go_router for all navigation, never Navigator.push directly
- Follow existing file naming: snake_case for files, PascalCase for classes
- Keep services in lib/core/services/, screens in lib/screens/
