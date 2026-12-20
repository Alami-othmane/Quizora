# Quizora — Summary of Recent Updates

This document summarizes all architectural, UI/UX, feature, and reliability updates applied across the **Quizora** Flutter frontend (and companion Spring Boot backend).

---

## 1. Frontend Architecture Refactoring

Refactored the Flutter codebase from flat top-level files into a clean, maintainable, feature-first architecture without overengineering:

- **State Management (`Provider` + `ChangeNotifier`)**:
  - Dedicated feature providers: `AuthProvider`, `DashboardProvider`, `LibraryProvider`, `StudioProvider`, `ActivityProvider`, `AttemptSessionProvider`, `GroupsProvider`, `GroupDetailProvider`, `LiveRoomsProvider`, `LiveRoomSessionProvider`, `AssistanceProvider`.
  - Business logic and API calls moved out of UI widgets; `setState` kept only for simple local UI state.
  - Consistent loading, refreshing, empty, and error states via shared state views (`lib/core/widgets/state_views.dart`).
- **Typed Models & JSON Serialization**:
  - Replaced dynamic JSON maps with strongly typed `json_serializable` models (`*.g.dart`) and Dart enums (`Role`, `Difficulty`, `QuestionType`, `QuestionTypeMode`, `LiveRoomState`, etc.).
- **Networking & Repository Pattern**:
  - Centralized `ApiClient` (`lib/core/network/api_client.dart`) handling auth headers, timeouts, file uploads/downloads, Render cloud origin (`https://quizora-backend-zlw7.onrender.com`), and ngrok support.
  - Clean `Service → Repository → Provider → Screen` data flow per feature.
  - Separated WebSocket lifecycle and reconnection logic into `LiveSocketService`.
- **Navigation (`GoRouter`)**:
  - Centralized named routes (`app_routes.dart`, `app_router.dart`) with authentication redirects, role-based navigation guards (Participant, Creator, Teacher), and deep-linking for shared quizzes.
  - Replaced jarring transitions with smooth page transitions.

---

## 2. Mobile-First UI/UX Redesign & Branding

Redesigned all screens for a cohesive, modern educational mobile experience (French UI preserved):

- **Design System**:
  - Replaced the old purple theme with a clean daylight palette: Deep Navy (`#0F1D36`), Crisp White (`#FFFFFF`), Soft Gray (`#F7F9FC`), and Teal (`#0D9488`) accent.
  - Standardized **Poppins** typography (`assets/fonts/Poppins-*.ttf`) and **Lucide** icons (`lucide_icons_flutter`) across the entire app.
- **Key Screen Upgrades**:
  - **Welcome & Auth (`welcome_screen.dart`, `auth_screen.dart`)**: Mobile-native welcome experience with guest exploration, clean login/register flows, and no unauthenticated dashboard access.
  - **Dashboard (`dashboard_screen.dart`, `workspace_shell.dart`)**: Personalized role-aware actions, real backend metrics only, and a modernized mobile bottom navigation bar.
  - **Public Library (`library_screen.dart`, `quiz_card.dart`)**: Guest browsing without unauthenticated room-code joining, mobile bottom-sheet search & filters, and fixed `RenderFlex` card overflow.
  - **Quiz Attempt (`attempt_screen.dart`, `attempt_session_provider.dart`)**: Clean mobile question layout, single-row `50px` bottom action bar (`<`, `Terminer`, `Suivante →`), and automatic answer saving when navigating between questions.
  - **Studio & Quiz Editor (`studio_screen.dart`, `quiz_editor_screen.dart`)**: Tappable 3-KPI strip, mobile `SegmentedButton` tabs, `ChoiceChip` filters, redesigned draft cards with action bottom sheets, and a responsive `LayoutBuilder` editor bottom bar.
- **App Icon & Splash Screen (Android + Web + Flutter)**:
  - Designed and bundled the new Quizora **Q** logo across Android legacy (`ic_launcher.png`), round (`ic_launcher_round.png`), adaptive (`mipmap-anydpi-v26`), monochrome vector drawables, Web icons (`Icon-192.png`, `Icon-512.png`, `favicon.png`, `manifest.json`), Android <12 & Android 12+ SplashScreen API, and Flutter `QuizoraLogoMark` / `QuizoraSplashScreen`.

---

## 3. Persistent Authentication

- Added `shared_preferences` (`lib/features/auth/services/auth_storage.dart`) so authenticated sessions persist across app restarts.
- Restores the active session on startup (`AuthProvider.restoreSession()`) behind the splash screen before routing.
- Automatically clears expired sessions and redirects on `401 Unauthorized` responses (`handleUnauthorized()`).
- Includes `AuthStorage.inMemory()` for deterministic automated testing.

---

## 4. AI Quiz Generation via OpenRouter (`openai/gpt-4o-mini`)

- **Backend (`backend/`)**:
  - Configured OpenRouter (`https://openrouter.ai/api/v1/chat/completions`, default model `openai/gpt-4o-mini`) in `application.properties`.
  - Added `POST /api/assistance/ai/quiz` in `AssistanceController.java` and `QuestionGeneration.java` supporting topic description, question count, difficulty, and `QuestionTypeMode` (`MCQ`, `OPEN`, `MIXED`).
- **Frontend (`frontend/`)**:
  - Added a creation mode bottom sheet (`create_quiz_mode_sheet.dart`) letting creators choose **Manual** or **AI generation**.
  - Added `AiQuizGeneratorScreen` (`ai_quiz_generator_screen.dart`) that generates a complete draft quiz and opens it directly in `QuizEditorScreen` for review and publishing.
- **Render `502 BAD_GATEWAY` Fix & Logging**:
  - Added secret-safe SLF4J diagnostics in `QuestionGeneration.java` (duration, model, HTTP status, `finish_reason`, sanitized OpenRouter error codes including HTTP 200 embedded errors, Jackson paths, validation failures).
  - Fixed the root cause of `502 BAD_GATEWAY` on Render (`MismatchedInputException` when `openai/gpt-4o-mini` returned scalar `"correct": 1` instead of `[1]`) by making `RawQuestion` deserialization resilient via `JsonNode` parsing and strengthening the system prompt.

---

## 5. Global Data Refresh & Cache Invalidation

- Added pull-to-refresh (`RefreshIndicator`) and consistent `RefreshActionButton` ("Actualiser") controls across Dashboard, Library, Studio, Activity, Groups, Group Detail, Live Rooms, and Live Room screens.
- Added silent refresh (`isRefreshing`) and `invalidate()` methods across all main providers so data stays fresh after edits, publishes, submissions, and joins.

---

## 6. Live Competitions: Host Controls & Freeze Fixes

- **Host "Question suivante" Button**:
  - Backend (`LiveRooms.java`): Allowed the host's `next(...)` action during `ACTIVE` rounds to immediately advance to the next question or finish the competition.
  - Frontend (`live_room_screen.dart`, `live_provider.dart`): Added host **Question suivante** / **Afficher les résultats finaux** controls during `ACTIVE` rounds.
- **Join Freeze & Stuck Screen Fixes**:
  - Added loading feedback and double-tap guards on `LiveRoomsScreen` while `POST /api/live/join` or room opening is in flight.
  - Added HTTP fallback resync (`refreshRoom()`), pull-to-refresh, AppBar `RefreshActionButton`, inline `Actualiser` reconnect action, `LiveSocketService.reconnectNow()`, and `WidgetsBindingObserver` app-resume sync inside `LiveRoomScreen`.
  - Updated backend `LiveSocketConfig.java` from `setAllowedOrigins` to `setAllowedOriginPatterns` for reliable WebSocket connections across Web and Render deployments.

---

## 7. Live Competition Sound Effects & Haptics

- **Audio Package & Bundled SFX (`pubspec.yaml`, `assets/sounds/`)**:
  - Added `audioplayers: ^6.8.1` and bundled 8 lightweight synthesized 16-bit 44.1 kHz `.wav` effects (~204 KB total): `player_join`, `question_start`, `choice_tap`, `answer_submit`, `countdown_tick`, `reveal_correct`, `reveal_wrong`, and `podium_fanfare`.
- **`LiveSoundService` (`lib/features/live/services/live_sound_service.dart`)**:
  - Low-latency playback (`PlayerMode.lowLatency` on mobile, standard mode on Web), lazy `AudioPlayer` initialization, safe handling of Web autoplay / missing native plugin errors, `SharedPreferences` mute persistence (`quizora_live_sound_muted`), and `LiveSoundService.silent()` for tests and demo mode.
- **State-Transition Triggers & Haptics (`lib/features/live/providers/live_provider.dart`)**:
  - Plays SFX strictly on live state transitions (never replayed on rebuilds, duplicate snapshots, initial open, mute, or `demonstration` mode).
  - Deduplicated final 5-second countdown ticks (stops for participants after submitting their answer; continues for the host).
  - Subtle mobile haptics (`HapticFeedback.selectionClick` / `lightImpact`) paired with choice taps and answer submission when unmuted.
- **AppBar Sound Toggle (`lib/features/live/screens/live_room_screen.dart`)**:
  - Added a `42×42` rounded mute/unmute toggle (`LucideIcons.volume2` / `LucideIcons.volumeX`) in `LiveRoomScreen` next to `RefreshActionButton` (hidden in demonstration mode).

---

## 8. Delete Own Quiz & Schema `ON DELETE CASCADE`

- **Database Migration (`backend/src/main/resources/db/migration/V3__quiz_delete_cascade.sql`)**:
  - Added a Flyway PostgreSQL migration configuring `ON DELETE CASCADE` across all quiz-dependent foreign keys (`quiz_versions`, `assignments`, `attempts`, `live_rooms`, `live_players`, `live_answers`, `question_proposals`) and making `quizzes_published_version` `DEFERRABLE INITIALLY DEFERRED`.
- **Backend Endpoint (`QuizController.java`, `Quizzes.java`)**:
  - Added `DELETE /api/quizzes/{id}` (`204 No Content`), restricted to the quiz's own author (`CREATOR`/`TEACHER` role + owner check; returns `403` for participants and `404` for non-owners). Clears `publishedId` and flushes before deleting the quiz.
- **Flutter Delete Flow (`quiz_service.dart`, `quiz_repository.dart`, `studio_provider.dart`, `studio_screen.dart`, `quiz_editor_screen.dart`)**:
  - Added a destructive **`Supprimer le quiz`** option in Studio's actions bottom sheet and a delete action button in `QuizEditorScreen`'s AppBar, both backed by a confirmation dialog (`showConfirmDialog`), cache invalidation across related providers, and confirmation feedback.

---

## 9. Dependencies Added (`pubspec.yaml`)

- **Runtime**: `provider`, `go_router`, `json_annotation`, `lucide_icons_flutter`, `shared_preferences`, `audioplayers`
- **Dev**: `build_runner`, `json_serializable`

---

## 10. Current Frontend Folder Structure

```text
lib/
  main.dart
  core/
    constants/     (api_constants.dart, enums.dart)
    network/       (api_client.dart, api_error.dart)
    router/        (app_router.dart, app_routes.dart, workspace_shell.dart)
    theme/         (app_colors.dart, app_spacing.dart, app_theme.dart)
    utils/         (file_exporter.dart, formatters.dart, ui_feedback.dart)
    widgets/       (app_layout.dart, common_widgets.dart, quizora_logo.dart, state_views.dart)
  features/
    assistance/    (models/, providers/, repositories/, screens/, services/, widgets/)
    attempts/      (models/, providers/, repositories/, screens/, services/, widgets/)
    auth/          (models/, providers/, repositories/, screens/, services/)
    dashboard/     (providers/, screens/)
    groups/        (models/, providers/, repositories/, screens/, services/)
    live/          (models/, providers/, repositories/, screens/, services/, widgets/)
    quizzes/       (models/, providers/, repositories/, screens/, services/, widgets/)
    welcome/       (screens/ — splash_screen.dart, welcome_screen.dart)
```

---

## 11. Verification Status

- **Flutter Static Analysis**: `flutter analyze --no-fatal-infos` — 0 errors, 0 warnings.
- **Flutter Tests**: `flutter test -j 1` — **28/28 tests passing** (`widget_test.dart`, `finition_test.dart`, `providers_and_models_test.dart`).
- **Android Resources**: `:app:processDebugResources` — **BUILD SUCCESSFUL**.
- **Backend Tests**: `mvnw.cmd clean test` — **BUILD SUCCESS**.
