# Real Estate App

> **A production-grade Flutter mobile application** for discovering, browsing, and managing real estate properties. Built with Clean Architecture, Firebase, and Cloudinary — connecting property seekers with verified listings and agents.

---

## Table of Contents

- [A. Project Overview](#a-project-overview)
- [B. Core Features](#b-core-features)
- [C. Technology Stack](#c-technology-stack)
- [D. Architecture & Project Structure](#d-architecture--project-structure)
- [E. System Design](#e-system-design)
- [F. External Services](#f-external-services)
- [G. Database — Firestore Collections](#g-database--firestore-collections)
- [H. Security Overview](#h-security-overview)
- [I. Localization](#i-localization)
- [J. Testing & Code Quality](#j-testing--code-quality)
- [K. Known Limitations](#k-known-limitations)
- [L. Installation & Setup](#l-installation--setup)
- [M. Documentation Roadmap](#m-documentation-roadmap)

---

## A. Project Overview

The **Real Estate App** is a cross-platform Flutter application (Android-first) that connects property seekers with real estate listings. Users can browse featured properties, explore by location and category, view detailed property information with photos and maps, save favorites, tour-book properties, chat with agents, and manage their profiles and their own listings.

| Attribute | Value |
|---|---|
| **App version** | 1.0.0+1 |
| **Flutter SDK** | ≥ 3.13.0 |
| **Dart SDK** | ^3.13.0 |
| **State management** | BLoC / Cubit (`flutter_bloc ^9.1.1`) |
| **Backend** | Firebase (Spark plan — no Cloud Functions) |
| **Target platforms** | Android (primary), iOS (secondary) |
| **Architecture** | Feature-first + Clean Architecture |

**Target users:** homebuyers, renters, property investors, and property owners listing their real estate.

---

## B. Core Features

Feature status is based on direct code and test inspection. Each item is classified as:
- ✅ **Implemented** — code present, behavior verified in tests or by inspection
- 🔄 **Partially Implemented** — core logic exists; edge cases or provider config unverified
- ⚠️ **UI Only / Placeholder** — screen/widget exists; backing logic is missing or stubbed
- ❌ **Not Implemented** — no code found; dependency present in `pubspec.yaml` only

| Feature | Status | Notes |
|---|---|---|
| **Splash Screen** | ✅ Implemented | Native splash via `flutter_native_splash`; routes to Onboarding / Auth / Home based on auth state. |
| **Onboarding** | ✅ Implemented | 3-page introductory flow; localized via ARB. |
| **Email / Password Auth** | ✅ Implemented | Firebase Auth — register, login, logout, password reset. |
| **Google Sign-In** | ✅ Implemented | `google_sign_in ^7.2.0` + Firebase Auth OAuth flow. |
| **Facebook Sign-In** | ⚠️ UI Only / Placeholder | Use case signature exists; production SDK configuration not verified. `authFacebookLoginMessage` ARB key hints at this. |
| **OTP Verification** | 🔄 Partially Implemented | Screen + `AuthCubit` states (`OtpVerificationSuccessState`, `OtpResentSuccessState`) exist; depends on Firebase Auth phone/email OTP provider configuration. |
| **Account Setup Flow** | ✅ Implemented | 4-step post-registration wizard: Location (map + GPS), Property Preferences, Payment Method, Personal Info with photo upload. |
| **Home Dashboard** | ✅ Implemented | Featured estates, top locations, top agents, nearby estates with device location. |
| **Estate Listings** | ✅ Implemented | Browse by category, featured, city, nearby, all estates. |
| **Estate Details** | ✅ Implemented | Full-screen gallery, amenities, description, location mini-map, agent card, ratings/reviews, Contact Agent, Book a Visit. |
| **Fullscreen Image Gallery** | ✅ Implemented | Swipe-navigable gallery viewer with semantics. |
| **Agent Details** | ✅ Implemented | Bio, rating, years of experience, published listings. |
| **Categories** | ✅ Implemented | 10 localized categories (Apartment, Villa, House, Office, Studio, Commercial, Townhouse, Penthouse, Land, Chalet). |
| **Favorites** | ✅ Implemented | Firestore subcollection `users/{uid}/favorites/{estateId}`; toggle via `FavoritesCubit`. |
| **Property Search** | ✅ Implemented | Keyword search + filter sheet (price range, bedrooms, bathrooms, listing type, property type, furnished). |
| **AI Search** | ✅ Implemented | `firebase_ai ^4.0.0` (Gemini) used in `SearchCubit` for natural-language queries. |
| **Voice Search** | ❌ Not Implemented | `speech_to_text ^7.5.0` is in `pubspec.yaml` but zero usage found in `lib/`. UI string `searchVoiceSearch` is defined but wired to nothing. |
| **Map View** | ✅ Implemented | Interactive map (`flutter_map` + OpenStreetMap tiles) showing estate pins; cluster-free; tap to open estate detail. |
| **Property Location Picker** | ✅ Implemented | Map-based picker (`PropertyLocationPickerScreen`); no manual lat/lng entry; center-pin or tap selection; reverse geocoding for display address; failure does not block submission. |
| **Tour Booking** | ✅ Implemented | `BookTourScreen`, `BookingCubit`; Firestore `bookings` collection; duplicate detection, cancel, status tracking. |
| **My Bookings** | ✅ Implemented | `BookingHistoryCubit`; lists user bookings with status and cancel action. |
| **Chat / Messaging** | ✅ Implemented | Real-time Firestore streaming; one conversation per customer–agent pair; first message atomically creates the conversation; archive; delete-for-me; copy message. |
| **Notifications** | ✅ Implemented | Firestore-based in-app notification documents; `flutter_local_notifications` for heads-up banners. Events: account created, chat message received, booking received/approved/rejected/status changed, listing published, personalized property matches. |
| **Property Management** | ✅ Implemented | `PropertyManagementScreen` + `MyPropertiesCubit`; list, add, delete own estates; image upload to Cloudinary; map-based location required. |
| **Profile Management** | ✅ Implemented | Avatar display, email verification status, quick actions. |
| **Edit Profile** | ✅ Implemented | Edit name, phone, photo; Cloudinary unsigned upload; synced to Firebase Auth display name. |
| **Settings** | ✅ Implemented | Theme selector (System / Light / Dark), language switcher (EN / AR), password reset, link to Add Property. |
| **Theme (Light / Dark / System)** | ✅ Implemented | `ThemeCubit` + `SharedPreferences` persistence; `AppTheme` defines both themes. |
| **Localization (EN / AR)** | ✅ Implemented | `flutter_localizations` + `intl`; 543-line `app_en.arb` template; `l10n.yaml` configured. |
| **Connectivity Gate** | ✅ Implemented | `ConnectivityGate` widget wraps the app; `ConnectivityCubit` monitors network; offline banner shown. |
| **Skeleton Loading** | ✅ Implemented | `AppSkeleton` widget; used in profile and listing screens. |
| **Responsive Scaling** | ✅ Implemented | `flutter_screenutil ^5.9.3` for all UI dimensions. |
| **DI (Dependency Injection)** | ✅ Implemented | GetIt + injectable; full registration in `lib/core/di/`. |
| **Firebase App Check** | 🔄 Partially Implemented | `firebase_app_check ^0.4.9` in dependencies; initialization not verified in `main.dart`. |
| **FCM Push Notifications** | ⚠️ Needs Verification | `firebase_messaging ^16.7.1` is a dependency; no server-side dispatch exists (Spark plan — no Cloud Functions). Token storage in Firestore not verified. True background push delivery unverified. |
| **Support / FAQ** | ✅ Implemented | Searchable FAQ page with expandable Q&A tiles; localized. |

---

## C. Technology Stack

| Technology | Version | Actual Usage |
|---|---|---|
| **Flutter** | SDK ^3.13.0 | Cross-platform UI framework |
| **Dart** | ^3.13.0 | Primary language |
| **flutter_bloc** | ^9.1.1 | State management via Cubit pattern throughout all features |
| **get_it** | ^9.2.1 | Service locator / dependency injection |
| **injectable** | (via get_it) | Code-generated DI wiring |
| **go_router** | ^18.0.1 | Declarative routing; shell routes for bottom nav; deep-link ready |
| **equatable** | ^2.0.7 | Value equality on all entities, states, and models |
| **flutter_screenutil** | ^5.9.3 | Responsive UI scaling (`.sp`, `.w`, `.h` extensions) |
| **flutter_svg** | ^2.3.0 | SVG icons and illustrations |
| **firebase_core** | ^4.15.0 | Firebase initialization (`FirebaseService.initialize()` in main) |
| **firebase_auth** | ^6.7.0 | Email/password auth, Google Sign-In OAuth |
| **cloud_firestore** | ^6.10.0 | Primary NoSQL database — all collections |
| **firebase_storage** | ^13.6.0 | Declared as dependency; image uploads actually go to Cloudinary |
| **firebase_ai** | ^4.0.0 | Gemini AI — natural language search in `SearchCubit` |
| **firebase_app_check** | ^0.4.9 | App integrity (initialization in `main.dart` not confirmed) |
| **firebase_messaging** | ^16.7.1 | FCM client SDK (see Known Limitations §K) |
| **google_sign_in** | ^7.2.0 | Google OAuth flow, integrated with Firebase Auth |
| **flutter_map** | ^8.3.2 | Interactive map widget (OpenStreetMap tiles via HTTPS) |
| **latlong2** | ^0.10.1 | Lat/Lng coordinate type used throughout map features |
| **geolocator** | ^14.0.3 | Device GPS positioning |
| **geocoding** | ^5.0.0 | Reverse geocoding (coordinates → human-readable address) |
| **geoflutterfire_plus** | ^0.0.34 | Geohash-based Firestore geoqueries for nearby estates |
| **permission_handler** | 13.0.2 | Runtime location, camera, gallery permissions |
| **image_picker** | ^1.2.3 | Gallery / camera image selection for profile and property images |
| **http** | ^1.3.0 | Cloudinary REST API calls (multipart upload) |
| **shared_preferences** | ^2.5.5 | Theme preference persistence |
| **internet_connection_checker_plus** | ^2.6.0 | Connectivity monitoring for `ConnectivityCubit` |
| **flutter_local_notifications** | ^22.3.3 | In-app heads-up notification banners |
| **flutter_native_splash** | ^2.4.8 | Native splash screen on Android/iOS |
| **flutter_localizations** | SDK | `MaterialLocalizations`, `CupertinoLocalizations`, `GlobalMaterialLocalizations` |
| **intl** | any | ARB message formatting, plurals, date formatting |
| **speech_to_text** | ^7.5.0 | **Declared but unused** — no calls found in `lib/` |
| **flutter_lints** | ^6.0.0 | Lint rules (dev dependency) |
| **flutter_launcher_icons** | ^0.14.4 | App icon generation (dev dependency) |

---

## D. Architecture & Project Structure

The application follows **Clean Architecture** with a **feature-first** directory organization.

### Architectural Layers

```
┌─────────────────────────────────────────────────────────┐
│  Presentation Layer                                      │
│  pages/ · widgets/ · cubit/ · states/                   │
│  Cubits emit states; Screens rebuild on BlocBuilder      │
├─────────────────────────────────────────────────────────┤
│  Domain Layer                                            │
│  entities/ · repositories/ (abstract) · usecases/       │
│  Pure Dart — no Flutter, no Firebase dependencies        │
├─────────────────────────────────────────────────────────┤
│  Data Layer                                              │
│  models/ · datasources/ · repositories/ (impl)          │
│  Maps Firestore documents ↔ Domain entities              │
├─────────────────────────────────────────────────────────┤
│  Core Layer (cross-cutting)                              │
│  di/ · router/ · theme/ · services/ · widgets/           │
│  errors/ · constants/ · helpers/ · utils/               │
└─────────────────────────────────────────────────────────┘
```

**Data flow:**
```
UI → Cubit → UseCase → Repository (interface) → RepositoryImpl → DataSource → Firebase / Cloudinary
                                   ↑ ResultFuture<T> / ResultVoid (Either-style typed results)
```

### Project Structure

```
lib/
├── main.dart                     # Entry point: WidgetsBinding → NativeSplash → Firebase → DI → runApp
├── app.dart                      # Root widget: MaterialApp.router + BlocProviders + ScreenUtil
├── firebase_options.dart         # FlutterFire generated platform config
│
├── core/
│   ├── constants/                # AppColors, AppStrings, AppDimensions, AppAssets
│   ├── cubits/                   # ConnectivityCubit (global)
│   ├── di/                       # dependency_injection.dart (GetIt registrations)
│   ├── errors/                   # Failure, ServerException, CacheException, AuthException
│   ├── helpers/                  # Extensions, date formatters, validators
│   ├── navigation/               # MainNavigationShell (floating pill bottom nav)
│   ├── router/                   # app_router.dart (go_router), route_names.dart
│   ├── services/                 # CloudinaryService, FirebaseService, NotificationService,
│   │                             #   LocalNotificationService, ConnectivityService
│   ├── theme/                    # AppTheme (light + dark), ThemeCubit
│   ├── usecases/                 # BaseUseCase<Type, Params>
│   ├── utils/                    # ResultFuture<T>, ResultVoid type aliases
│   └── widgets/                  # AppButton, AppEmptyState, AppSkeleton, ConnectivityGate,
│                                 #   PersonAvatar, AppFeedback
│
├── features/
│   ├── account_setup/            # 4-step onboarding: location, preferences, payment, personal info
│   ├── agent/                    # AgentDetailsScreen, AgentDetailsCubit, AgentModel
│   ├── auth/                     # Login, Register, ForgotPassword, OTP, WelcomeScreen; AuthCubit
│   ├── booking/                  # BookTourScreen, BookingHistoryScreen, BookingDetailScreen
│   │                             #   BookingCubit, BookingHistoryCubit
│   ├── category/                 # CategoryListingsScreen
│   ├── chat/                     # ChatScreen (conversation list), ConversationScreen (messages)
│   │                             #   ChatCubit, ChatRepository, ChatRemoteDataSource
│   ├── estate/                   # AddPropertyScreen, PropertyManagementScreen,
│   │                             #   PropertyLocationPickerScreen; MyPropertiesCubit; EstateEntity
│   ├── estate_details/           # EstateDetailsScreen, reviews, gallery; EstateDetailsCubit
│   ├── favorites/                # FavoritesScreen, FavoritesCubit
│   ├── home/                     # HomeScreen, HomeCubit; featured/nearby/top-agents sections
│   ├── listing/                  # ListingScreen (all / featured / category / nearby)
│   ├── map/                      # EstateMapScreen, MapCubit (geoflutterfire_plus queries)
│   ├── notifications/            # NotificationsScreen, NotificationsCubit, NotificationTile
│   ├── onboarding/               # OnboardingScreen (3 pages)
│   ├── profile/                  # ProfileScreen, EditProfileScreen, SettingsScreen
│   │                             #   ProfileCubit
│   ├── search/                   # SearchScreen, SearchFilterSheet; SearchCubit (Gemini AI)
│   ├── splash/                   # SplashScreen; redirects on auth state
│   └── support/                  # SupportScreen (FAQ)
│
└── l10n/
    ├── app_en.arb                # English template (543 lines, ~160 message keys)
    ├── app_ar.arb                # Arabic translations
    └── generated/                # app_localizations.dart (generated by flutter gen-l10n)
```

---

## E. System Design

### E.1 — System Context

```mermaid
flowchart TB
    User(["👤 User\n(Android / iOS)"])

    subgraph App["Real Estate App (Flutter)"]
        direction TB
        UI["UI Layer\n(Screens / Widgets)"]
        BLoC["State Layer\n(Cubits / BLoC)"]
        Data["Data Layer\n(Repositories / DataSources)"]
    end

    subgraph Firebase["Google Firebase"]
        Auth["Firebase Auth\n(Email, Google)"]
        FS["Cloud Firestore\n(NoSQL Database)"]
        FAI["Firebase AI\n(Gemini — AI Search)"]
        FAC["Firebase App Check\n(Attestation)"]
        FCM["Firebase Messaging\n(FCM client only)"]
    end

    Cloudinary["☁️ Cloudinary\n(Image CDN — unsigned upload)"]
    OSM["🗺️ OpenStreetMap\n(Map tiles via HTTPS)"]
    Geocoding["📍 Geocoding\n(device OS / platform API)"]

    User -->|"Touch / Input"| UI
    UI -->|"Events"| BLoC
    BLoC -->|"Calls"| Data
    Data -->|"Auth ops"| Auth
    Data -->|"Read / Write / Stream"| FS
    Data -->|"Gemini prompts"| FAI
    Data -->|"Multipart POST"| Cloudinary
    UI -->|"Renders tiles"| OSM
    Data -->|"placemarkFromCoordinates"| Geocoding
    FCM -.->|"Client-side only\n(no server dispatch)"| App
    FAC -.->|"App integrity token"| Firebase
```

### E.2 — Container Diagram

```mermaid
flowchart LR
    subgraph Mobile["Flutter Mobile App"]
        Router["go_router\nNavigation Shell"]
        DI["GetIt DI Container\ninjection_container.dart"]

        subgraph Features["Feature Modules"]
            Auth2["auth"]
            Home2["home"]
            Estate["estate / estate_details"]
            Search2["search (Gemini AI)"]
            Chat2["chat"]
            Booking2["booking"]
            Map2["map"]
            Notif["notifications"]
            Profile2["profile"]
        end

        subgraph Core2["Core"]
            Theme2["ThemeCubit"]
            Conn["ConnectivityCubit"]
            CloudSvc["CloudinaryService"]
            NotifSvc["NotificationService"]
        end
    end

    subgraph FirebaseProject["Firebase Project"]
        FAuth["Firebase Auth"]
        FStore["Cloud Firestore"]
        FGemini["Firebase AI / Gemini"]
    end

    CDN["Cloudinary CDN"]
    OSM2["OpenStreetMap Tiles"]

    Router --> Features
    DI --> Features
    DI --> Core2
    Features --> FAuth
    Features --> FStore
    Search2 --> FGemini
    CloudSvc --> CDN
    Map2 --> OSM2
    NotifSvc --> FStore
```

### E.3 — Application Startup Sequence

```mermaid
sequenceDiagram
    participant OS as Android OS
    participant Main as main.dart
    participant Splash as NativeSplash
    participant FB as FirebaseService
    participant DI as dependency_injection
    participant App as RealEstateApp

    OS->>Main: launch app
    Main->>Main: WidgetsFlutterBinding.ensureInitialized()
    Main->>Splash: FlutterNativeSplash.preserve()
    Note over Splash: Native splash shown to user
    Main->>FB: FirebaseService.initialize()
    FB->>FB: Firebase.initializeApp(options: DefaultFirebaseOptions)
    FB-->>Main: Firebase ready
    Main->>DI: initDependencies()
    DI->>DI: Register services, repos, cubits via GetIt
    DI-->>Main: DI container ready
    Main->>App: runApp(RealEstateApp())
    App->>App: Wrap with MultiBlocProvider + ScreenUtilInit + MaterialApp.router
    App->>Splash: FlutterNativeSplash.remove() (from SplashScreen)
    App-->>OS: First frame rendered
```

### E.4 — High-Level Data Flow (Favorites)

```mermaid
sequenceDiagram
    participant UI as EstateDetailsScreen
    participant Cubit as EstateDetailsCubit
    participant Repo as FavoritesRepository
    participant DS as FavoritesRemoteDataSource
    participant FS as Cloud Firestore

    UI->>Cubit: toggleFavorite(estateId, userId)
    Cubit->>Repo: addFavorite(estateId) / removeFavorite(estateId)
    Repo->>DS: setDocument / deleteDocument
    DS->>FS: users/{uid}/favorites/{estateId}  set / delete
    FS-->>DS: success / error
    DS-->>Repo: Right(unit) / Left(ServerFailure)
    Repo-->>Cubit: ResultVoid
    Cubit->>Cubit: emit EstateDetailsLoaded(isFavorite: ...)
    Cubit-->>UI: BlocBuilder rebuilds favorite icon
```

---

## F. External Services

| Service | Provider | Used For | Integration Method | Notes |
|---|---|---|---|---|
| **Firebase Auth** | Google / Firebase | Email/password login, Google Sign-In | `firebase_auth` SDK | Email + Google confirmed. Facebook requires additional native SDK setup. |
| **Cloud Firestore** | Google / Firebase | All persistent data storage | `cloud_firestore` SDK | Streaming used for chat, notifications, map; one-shot queries elsewhere. |
| **Firebase AI (Gemini)** | Google / Firebase | AI-powered natural language property search | `firebase_ai` SDK | Called from `SearchCubit` |
| **Firebase App Check** | Google / Firebase | App integrity attestation | `firebase_app_check` SDK | Dependency present; initialization in `main.dart` not confirmed. |
| **Firebase Cloud Messaging** | Google / Firebase | FCM client token | `firebase_messaging` SDK | **No server-side dispatch** — Spark plan has no Cloud Functions. Background push delivery not verified. In-app notifications use Firestore writes + `flutter_local_notifications`. |
| **Cloudinary** | Cloudinary | Profile photos + property images | Direct HTTPS multipart POST to `api.cloudinary.com/v1_1/{cloudName}/image/upload` | Unsigned uploads via upload preset `RealEstate`, cloud `xo5cninj`. No API secret in client. Returns `secure_url`. |
| **OpenStreetMap** | OSMF | Map tiles | `flutter_map` renders HTTPS tile URLs | No API key required; subject to OSM tile server usage policy. |
| **Geocoding (platform)** | OS / Google | Reverse geocoding (lat/lng → address) | `geocoding` package | Failure does not block property submission. |
| **Device GPS** | OS hardware | User location, nearby estates | `geolocator` package | Permission requested at runtime. |

> **FCM Limitation:** This app is on the **Firebase Spark (free) plan**, which does not allow Cloud Functions. Therefore, there is **no backend process that dispatches FCM push messages** to other users. Notifications between users (e.g. "new message from agent") are implemented as **Firestore document writes** (`/notifications/{id}`). The recipient reads these when the app is active. The `flutter_local_notifications` package shows an in-app banner when the notification targets the currently signed-in user. True background push to inactive app instances is **not implemented**.

---

## G. Database — Firestore Collections

### Collections Overview

| Collection | Purpose | Confirmed Source |
|---|---|---|
| `users` | User profiles, preferences, payment method | `auth` data sources, `account_setup` |
| `estates` | Property listings | `estate` repository + data source |
| `agents` | Agent profiles linked to user accounts | `agent` repository + data source |
| `bookings` | Tour booking records | `booking` repository |
| `conversations` | Chat conversations between customer and agent | `chat` repository |
| `conversations/{id}/messages` | Individual chat messages (subcollection) | `chat` remote data source |
| `notifications` | In-app notification documents per recipient | `notification` repository |
| `users/{uid}/favorites/{estateId}` | Per-user saved/favorited estates (subcollection) | `favorites` data source |
| `estates/{id}/reviews` | Estate reviews and ratings (subcollection) | `estate_details` data source |

> **Note:** A `categories` collection is referenced in category listings; its structure was not directly verified in a data source file — it may be static client-side data or a Firestore collection.

### Entity-Relationship Diagram

```mermaid
erDiagram
    USERS {
        string userId PK
        string name
        string email
        string phone
        string profileImageUrl
        number locationLat
        number locationLng
        string locationAddress
        array preferredRealEstateTypes
        string paymentMethod
        bool accountSetupCompleted
        timestamp updatedAt
    }

    ESTATES {
        string id PK
        string titleEn
        string titleAr
        string descriptionEn
        string descriptionAr
        number price
        string pricePeriod
        string listingType
        string categoryId FK
        string agentId FK
        string ownerId FK
        number locationLat
        number locationLng
        string locationAddress
        string coverImage
        array images
        int bedrooms
        int bathrooms
        string area
        bool isFurnished
        array amenities
        number rating
        int reviewCount
        bool isFeatured
        bool isAvailable
        string status
        timestamp createdAt
    }

    AGENTS {
        string id PK
        string userId FK
        string agencyName
        string bio
        int yearsOfExperience
        number rating
        int reviewCount
        bool isVerified
        timestamp createdAt
    }

    BOOKINGS {
        string id PK
        string estateId FK
        string customerId FK
        string agentUserId FK
        string customerName
        string customerEmail
        string customerPhone
        string visitDate
        string timeSlot
        string notes
        string status
        timestamp createdAt
    }

    CONVERSATIONS {
        string id PK
        array participantIds
        string customerId FK
        string agentId FK
        array estateIds
        string lastMessage
        timestamp lastMessageAt
        string firstMessageId
        bool archivedByCustomer
        bool archivedByAgent
        timestamp createdAt
    }

    MESSAGES {
        string id PK
        string conversationId FK
        string senderId FK
        string text
        bool deletedForSender
        bool deletedForRecipient
        timestamp createdAt
    }

    NOTIFICATIONS {
        string id PK
        string recipientId FK
        string type
        string title
        string body
        bool isRead
        string entityType
        string entityId
        string deduplicationKey
        timestamp createdAt
    }

    REVIEWS {
        string id PK
        string estateId FK
        string userId FK
        string userName
        string userProfileImage
        number rating
        string comment
        timestamp createdAt
    }

    USERS ||--o{ BOOKINGS : "makes"
    USERS ||--o{ CONVERSATIONS : "participates in"
    USERS ||--o{ NOTIFICATIONS : "receives"
    AGENTS ||--o{ ESTATES : "lists"
    ESTATES ||--o{ REVIEWS : "has"
    ESTATES ||--o{ BOOKINGS : "booked for"
    CONVERSATIONS ||--o{ MESSAGES : "contains"
```

---

## H. Security Overview

### Firestore Security Rules

The file `firestore.rules` (331 lines, deployed) defines access control.

| Collection | Read | Write | Notes |
|---|---|---|---|
| `users/{userId}` | Any authenticated user | Owner only (`request.auth.uid == userId`) | ⚠️ Broad read: any signed-in user can read any profile |
| `estates` | Public (unauthenticated) | Authenticated users (owner can delete) | Estate documents are public for browsing |
| `agents` | Public | Agent's linked user only | |
| `bookings/{bookingId}` | Booking party (customer or agent) | Customer creates; booking party updates | |
| `conversations/{id}` | Participants only | Atomic creation requires `firstMessageId` + `existsAfter()` guard | Strong consistency check prevents race conditions |
| `conversations/{id}/messages` | Conversation participants | Participant writes | |
| `notifications/{id}` | Recipient only | Recipient reads/updates; `isChatPeer` and `isBookingParty` can write | Cross-user writes by design for notification delivery |

**Security findings:**
- `/users` has **broad read** (`allow read: if signedIn()`). Consider field-level masking for PII (phone, payment method).
- No server-side admin role enforcement — there is no admin SDK or Cloud Function.
- Rules are **not tested against the Firestore emulator** in CI; test coverage for security rules is absent.
- `firebase_app_check` integration is declared but initialization in `main.dart` is **unconfirmed**.

### Image Uploads (Cloudinary)
- Unsigned uploads via upload preset — **no API secret in client code**.
- Cloud name `xo5cninj` and preset `RealEstate` are hardcoded in `CloudinaryServiceImpl`.
- File type/size restrictions should be configured in the Cloudinary dashboard upload preset.

---

## I. Localization

| Attribute | Value |
|---|---|
| **Configuration file** | `l10n.yaml` |
| **Template ARB** | `lib/l10n/app_en.arb` |
| **Output file** | `lib/l10n/generated/app_localizations.dart` |
| **Languages** | English (`en`), Arabic (`ar`) |
| **Message count (EN)** | ~160 message keys across all features |
| **ARB file size** | 543 lines |
| **Plurals** | Yes — `bookingHistoryCount` uses ICU plural syntax |
| **Parametrized messages** | Yes — price, counts, dates, errors |
| **Generation** | `flutter gen-l10n` via `flutter.generate: true` in `pubspec.yaml` |

**Coverage:** All UI-visible strings in Home, Search, Auth, Estate Details, Booking, Chat, Notifications, Profile, Settings, Map, Favorites, Support, and Property Management are externalized. The ARB includes all 10 property category names.

**To add a language:** Create `lib/l10n/app_{locale}.arb` and add `supportedLocales` to `MaterialApp`.

---

## J. Testing & Code Quality

### Test Suite

| Metric | Value |
|---|---|
| **Total test files** | 41 |
| **Last confirmed run** | 154 / 154 passed (`flutter test`) |
| **Analysis** | 0 issues (`flutter analyze --no-pub`) |

> **Note:** The 154-test run result is from a prior session. Re-run `flutter test` to confirm current state after any new changes.

### Test Coverage by Feature

| Test Area | Files |
|---|---|
| **Core** | `connectivity_cubit_test`, `app_router_test`, `theme_cubit_test`, `app_feedback_test`, `person_avatar_test` |
| **Auth** | Covered via router and integration flows |
| **Agent** | `agent_model_test`, `agent_details_cubit_test`, `agent_details_screen_test` |
| **Booking** | `booking_model_test`, `booking_cubit_test`, `booking_history_cubit_test`, `book_tour_screen_test`, `booking_details_screen_test` |
| **Chat** | `chat_models_test`, `chat_repository_impl_test`, `chat_cubit_test`, `chat_ui_test` |
| **Estate / Property** | `estate_location_model_test`, `my_properties_cubit_test`, `property_location_selection_test` |
| **Estate Details** | `estate_favorites_remote_data_source_test`, `estate_details_contact_agent_test`, `estate_favorite_button_test`, `property_info_section_test`, `submit_review_bottom_sheet_test` |
| **Favorites** | `favorites_cubit_test` |
| **Home** | `agent_card_navigation_test` |
| **Map** | `estate_map_screen_test`, `map_cubit_test` |
| **Notifications** | `notification_model_test`, `notifications_cubit_test`, `notification_tile_test`, `notification_service_test` |
| **Profile** | `profile_cubit_test`, `profile_screen_test` |
| **Search** | `search_repository_impl_test`, `search_cubit_test`, `search_filter_sheet_test`, `search_screen_test` |
| **Navigation** | `navigation_overflow_test` (floating pill bottom nav overflow regression) |

### Commands

```bash
# Run all tests
flutter test

# Static analysis
flutter analyze --no-pub

# Debug build
flutter build apk --debug
```

---

## K. Known Limitations

| # | Limitation | Detail |
|---|---|---|
| 1 | **No backend push notifications** | Spark plan prohibits Cloud Functions. FCM client SDK is integrated but no server dispatches messages. Users only receive in-app Firestore-based notifications while the app is active. |
| 2 | **Voice search not implemented** | `speech_to_text ^7.5.0` is in `pubspec.yaml` and UI strings are defined, but no code integrates it. |
| 3 | **Facebook Sign-In incomplete** | Use case signature and UI exist; native Facebook App ID configuration in Firebase and `AndroidManifest.xml` has not been verified. |
| 4 | **Firebase App Check not confirmed** | The package is a dependency but its initialization in `main.dart` could not be confirmed in the current source. |
| 5 | **Broad user profile read** | `/users/{userId}` is readable by any authenticated user. Phone and payment method fields are exposed to other signed-in users. |
| 6 | **No Firestore emulator tests** | Security rules are unvalidated by automated tests. Bugs in rules require manual testing against the live project. |
| 7 | **No offline caching** | `cloud_firestore` offline persistence is not explicitly enabled. Data is unavailable when disconnected. |
| 8 | **No CI/CD pipeline** | No GitHub Actions or equivalent workflow for automated testing on PRs. |
| 9 | **No LICENSE file** | The repository does not include an open-source license. |
| 10 | **Firebase Storage declared but unused** | `firebase_storage ^13.6.0` is in `pubspec.yaml`; actual uploads go to Cloudinary via HTTP. This adds unnecessary dependency size. |
| 11 | **`geoflutterfire_plus` geoqueries** | Nearby estate queries use geohash bounding boxes, not true radius queries. Results near geohash cell edges may be missed or over-fetched. |
| 12 | **iOS not verified** | The app targets Android primarily. iOS platform files exist but have not been built or tested in this repository's history. |

---

## L. Installation & Setup

### Prerequisites

- [Flutter](https://flutter.dev/docs/get-started/install) ≥ 3.13.0
- [Dart](https://dart.dev/get-dart) (bundled with Flutter)
- Android Studio / VS Code with Flutter + Dart extensions
- Git
- A Firebase project with Auth, Firestore, and (optionally) Messaging enabled
- A [Cloudinary](https://cloudinary.com) account with an unsigned upload preset

### Steps

**1. Clone**
```bash
git clone https://github.com/EssamIbrahim6/Real-Estate.git
cd Real-Estate
```

**2. Install dependencies**
```bash
flutter pub get
```

**3. Configure Firebase**

```bash
# Install FlutterFire CLI (once)
dart pub global activate flutterfire_cli

# Configure for your Firebase project
flutterfire configure
```

This generates `lib/firebase_options.dart`, `android/app/google-services.json`, and `ios/Runner/GoogleService-Info.plist`.

> The repository includes an existing `firebase_options.dart`. Replace it with your own project's configuration.

**4. Configure Cloudinary**

In `lib/core/services/cloudinary_service.dart`, update:
```dart
CloudinaryServiceImpl(
  cloudName: 'YOUR_CLOUD_NAME',   // default: 'xo5cninj'
  uploadPreset: 'YOUR_PRESET',    // default: 'RealEstate'
)
```

Create an **unsigned upload preset** in your Cloudinary dashboard:
- Resource type: `image`
- Recommended folder: `RealEstate/profiles`
- Set file size / allowed formats restrictions

**5. Deploy Firestore Security Rules**
```bash
firebase deploy --only firestore:rules
```

**6. Run**
```bash
flutter run
```

### Build

```bash
flutter build apk          # Android release APK
flutter build appbundle    # Android App Bundle (Play Store)
flutter build ios          # iOS (requires macOS + Xcode)
```

---

## M. Documentation Roadmap

The following documentation improvements are recommended for future contributors:

| Priority | Document | Description |
|---|---|---|
| High | `docs/ARCHITECTURE.md` | Detailed layer responsibilities, data flow diagrams, Cubit lifecycle |
| High | `docs/FIRESTORE_RULES.md` | Rule logic walkthrough, known gaps, emulator test plan |
| High | `docs/FCM_NOTIFICATIONS.md` | Current Spark-plan limitations, upgrade path to Cloud Functions |
| Medium | `docs/CONTRIBUTING.md` | Branch naming, PR process, commit message convention |
| Medium | `docs/API_CONTRACTS.md` | Firestore document schemas with field types and constraints |
| Medium | `docs/CLOUDINARY_SETUP.md` | Step-by-step Cloudinary configuration guide |
| Medium | `LICENSE` | Add an open-source license (MIT recommended) |
| Low | `docs/TESTING.md` | Test coverage goals, mock strategy, Firestore emulator setup |
| Low | `screenshots/` | Annotated screenshots for each key screen |

---

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/my-feature`
3. Follow existing Clean Architecture + feature-first structure
4. Run analysis and tests before committing:
   ```bash
   flutter analyze --no-pub
   flutter test
   ```
5. Submit a pull request with a clear description

---

## License

> **No LICENSE file found in this repository.** Please add an appropriate open-source license (e.g., MIT, Apache 2.0) based on project requirements before accepting external contributions.
