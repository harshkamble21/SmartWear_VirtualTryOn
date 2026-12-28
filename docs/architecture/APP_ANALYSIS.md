# SmartWear (Virtual Try-On AI) — Comprehensive Architectural & Codebase Analysis

## Visual system update (Prompt 4B)

The visible brand name is `SmartWear`, with the tagline `Try it. Love it. Wear it.`.
The reusable visual primitives are [SmartWearLogo](lib/shared/widgets/smartwear_logo.dart),
[PressableScale](lib/shared/widgets/motion/pressable_scale.dart), and [Marquee](lib/shared/widgets/motion/marquee.dart).
Motion durations and curves are centralized in [app_motion.dart](lib/core/theme/app_motion.dart).
The persisted reduce-motion preference is exposed by
[reduceMotionProvider](lib/core/providers/reduce_motion_provider.dart) and is available from the
customer profile. The brand mark is an original code-drawn composition and is also exported as
[smartwear_mark.svg](assets/brand/smartwear_mark.svg); no external media was added.

> **Document Version:** 1.0.0  
> **Target Revision Date:** 2026-10-26  
> **Scope:** Full repository audit and UI redesign safety baseline  
> **Workspace:** `e:/SmartWear-main`  
> **Document Purpose:** Permanent reference specification and contractual boundary map for redesigned frontend UI screens.

---

## Table of Contents
1. [Overview](#1-overview)
2. [Project Structure](#2-project-structure)
3. [Dependencies](#3-dependencies)
4. [State Management & Dependency Injection](#4-state-management--dependency-injection)
5. [Navigation & Routing](#5-navigation--routing)
6. [Screens Inventory](#6-screens-inventory)
7. [Reusable Widgets & Design System](#7-reusable-widgets--design-system)
8. [Data Layer: Cloud Firestore](#8-data-layer-cloud-firestore)
9. [Data Layer: Cloudinary](#9-data-layer-cloudinary)
10. [Virtual Try-On Feature](#10-virtual-try-on-feature)
11. [Models & Business Logic](#11-models--business-logic)
12. [UI-Redesign Safety Map](#12-ui-redesign-safety-map)
13. [Quality, Risks & Open Questions](#13-quality-risks--open-questions)
14. [How to Use This File](#14-how-to-use-this-file)

---

## 1. Overview

### 1.1 Application Summary
**SmartWear** (internal package title: `Virtual Try-On AI`) is a mobile fashion application built with Flutter, focused on real-time catalogue exploration and AI-assisted virtual garment try-on (VTON). The app allows shoppers to browse a clothing collection, inspect garment details, upload a personal full-body photo, and generate a photorealistic try-on result powered by an off-device FASHN VTON 1.5 worker. It also features a role-gated administrative suite for product curation and demonstration seeding.

### 1.2 Target Audience & User Persona
1. **Shoppers / Customers:** Users seeking to visualize apparel items on their own body before making fashion choices. They interact anonymously or via customer accounts, browse categories, filter products, select garments, submit try-on requests, inspect generated renders, and access previous try-on history.
2. **Catalogue Administrators:** Store managers who maintain apparel metadata, manage inventory visibility, upload verified flat-lay product imagery to Cloudinary, and seed demo collections.

### 1.3 Core User Journeys
* **Browse & Search:** Customers launch into `HomeScreen` (`/`), review hero promotions and curated category chips, search for products, or tap into `CatalogScreen` (`/catalog`) with category filtering and keyword searches.
* **Product Detail & Selection:** Customers select an apparel card to inspect `GarmentDetailScreen` (`/garment/:id`). They view pricing in Indian Rupees (₹ INR), descriptions, ratings, demo badges, and tap "Select this garment" to stage the piece into the virtual try-on flow.
* **Virtual Try-On Execution:** In `TryOnScreen` (`/try-on`), the user provides a personal full-body photo via camera or photo gallery, inspects the staged garment image, reviews privacy warnings, and triggers generation. The image is compressed on-device (max 768px, JPEG 85%), uploaded to Cloudinary, and queued in Firestore.
* **Result Inspection & History:** Customers track real-time queue states (uploading, pending, processing) in `TryOnScreen` and `ResultScreen` (`/results`). When complete, the high-resolution JPEG is pulled from Cloudinary and rendered. Past try-on jobs tied to the active user UID can be browsed and re-opened via the history pane.
* **Authentication & Role Routing:** In `WelcomeScreen` (`/welcome`) and `AuthScreen` (`/sign-in`, `/sign-up`, `/forgot-password`), users sign in or register with email and password. Upon sign-in, Firebase ID token custom claims (`admin: true`) are inspected. Administrators are routed to `/admin`, while regular customers land on `/`.
* **Catalogue Administration:** Authorized administrators in `AdminScreen` (`/admin`) and `ProductEditorScreen` (`/admin/product`) can execute transactional demo seeds, create new products, upload garment imagery to Cloudinary, edit descriptions/pricing, and toggle product visibility (`isActive`).

> [!NOTE]
> **E-Commerce Data Layer Status:** The app data layer (Phase 2) is fully implemented with models, repositories, Riverpod providers, Firestore rules, and indexes for Cart, Wishlist, Addresses, User Profile, and Orders. Customer Cart, Checkout, and Wishlist screens will be wired in upcoming prompts.

### 1.4 Technical Identity & Specifications
| Parameter | Value | Source File |
| :--- | :--- | :--- |
| **App Name** | `Virtual Try-On AI` (display label: `Virtual Try-On AI` / branding: `SmartWear`) | [AndroidManifest.xml](file:///e:/SmartWear-main/android/app/src/main/AndroidManifest.xml#L4), [pubspec.yaml](file:///e:/SmartWear-main/pubspec.yaml#L1) |
| **Package / Application ID** | `com.smartwear.virtual_try_on_ai` | [build.gradle.kts](file:///e:/SmartWear-main/android/app/build.gradle.kts#L20), [AndroidManifest.xml](file:///e:/SmartWear-main/android/app/src/main/AndroidManifest.xml#L1) |
| **App Version** | `1.0.0+1` | [pubspec.yaml](file:///e:/SmartWear-main/pubspec.yaml#L19) |
| **Dart SDK Constraint** | `^3.13.5` (lockfile resolved: `>=3.13.5 <4.0.0`) | [pubspec.yaml](file:///e:/SmartWear-main/pubspec.yaml#L22), [pubspec.lock](file:///e:/SmartWear-main/pubspec.lock#L654) |
| **Flutter SDK** | `>=3.47.0` | [pubspec.lock](file:///e:/SmartWear-main/pubspec.lock#L655) |
| **Supported Platforms** | **Android only**. iOS, Web, macOS, Linux, and Windows are explicitly configured to throw `UnsupportedError`. | [firebase_options.dart](file:///e:/SmartWear-main/lib/firebase_options.dart#L19-L52) |
| **Android Min SDK** | `23` (`flutter.minSdkVersion`) | [build.gradle.kts](file:///e:/SmartWear-main/android/app/build.gradle.kts#L23), [SETUP_FIREBASE.md](file:///e:/SmartWear-main/docs/setup/SETUP_FIREBASE.md#L46) |
| **Android Compile/Target SDK** | Flutter SDK default (`flutter.compileSdkVersion`, `flutter.targetSdkVersion`) | [build.gradle.kts](file:///e:/SmartWear-main/android/app/build.gradle.kts#L10-L24) |
| **Java / JVM Target** | Java 17 | [build.gradle.kts](file:///e:/SmartWear-main/android/app/build.gradle.kts#L14-L45) |

---

## 2. Project Structure

### 2.1 Directory Tree (`lib/`)
```text
lib/
├── app.dart                                # MaterialApp.router root setup with theme and router bindings
├── firebase_options.dart                   # FlutterFire generated Android client configuration
├── main.dart                               # Application entry point with async Firebase initialization
├── core/                                   # Cross-cutting platform and infrastructure code
│   ├── config/
│   │   ├── cloudinary_config.dart          # Cloudinary cloud name, upload presets, and payload constraints
│   │   └── firebase_setup.dart             # Firebase readiness provider and setup exception
│   ├── router.dart                         # GoRouter configuration, route table, and auth redirect guards
│   ├── services/
│   │   └── cloudinary_service.dart         # Multipart upload client for product & try-on imagery
│   └── theme/
│       └── app_theme.dart                  # Material 3 light design system, color tokens, and element styles
├── features/                               # Feature-based domain modules
│   ├── addresses/
│   │   ├── models/
│   │   │   └── address.dart                # User delivery address model, pincode & phone validation
│   │   └── repositories/
│   │       └── address_repository.dart     # Firestore address CRUD and single-default batch management
│   ├── admin/
│   │   ├── admin_orders_screen.dart        # Admin orders list with status transitions and stock decrement
│   │   ├── admin_screen.dart               # Admin dashboard for product management and demo data seeding
│   │   ├── product_editor_controller.dart  # Riverpod Notifier for multi-image upload and product saving
│   │   ├── product_editor_screen.dart      # Form interface for creating/editing products and uploading images
│   │   └── product_form_validation.dart    # Pure validation functions for product creation and updating
│   ├── auth/
│   │   ├── auth_repository.dart            # FirebaseAuth abstraction, ID token watcher, and session provider
│   │   └── auth_screens.dart               # WelcomeScreen, AuthScreen (Sign in/up/reset), and ProfileScreen
│   ├── cart/
│   │   ├── models/
│   │   │   ├── cart_item.dart              # CartItem model with deterministic document ID builder
│   │   │   └── cart_line.dart              # Joined cart line with product stock and pricing validation
│   │   └── repositories/
│   │       └── cart_repository.dart        # User cart CRUD, variant merging, and qty clamping
│   ├── catalog/
│   │   ├── models/
│   │   │   ├── garment_model.dart          # UI Garment entity, category enums, and model mapping
│   │   │   └── product.dart                # Firestore Product data model, backward-compatible extended fields
│   │   ├── repositories/
│   │   │   └── product_repository.dart     # Firestore CRUD operations, query streams, and seed transaction
│   │   └── screens/
│   │       ├── catalog_screen.dart         # Grid catalogue with search and category filtering
│   │       └── garment_detail_screen.dart  # Detailed apparel view with selection trigger for VTON
│   ├── home/
│   │   └── home_screen.dart                # Main storefront page, banner hero, category scroll, and picks
│   ├── orders/
│   │   ├── models/
│   │   │   ├── app_order.dart              # Complete order model with snapshots of items and address
│   │   │   ├── order_item.dart             # Immutable order line snapshot
│   │   │   └── order_status.dart           # Enum (placed, confirmed, shipped, delivered, cancelled)
│   │   └── repositories/
│   │       └── order_repository.dart       # Customer cancellation and Admin transaction stock decrement
│   ├── profile/
│   │   ├── models/
│   │   │   └── user_profile.dart           # UserProfile entity (name, phone, photoUrl, createdAt)
│   │   └── repositories/
│   │       └── profile_repository.dart     # Profile persistence and first-sign-in document creation
│   ├── results/
│   │   └── result_screen.dart              # Try-on render display, polling fallback, and history drawer
│   ├── shell/
│   │   └── app_shell.dart                  # Bottom navigation shell with dynamic cart count badge
│   ├── try_on/
│   │   ├── providers/
│   │   │   ├── try_on_flow_provider.dart   # Transient flow state (selected garment and person XFile)
│   │   │   └── try_on_job_provider.dart    # Active VTON job state machine, stream watcher, and timeout handler
│   │   ├── services/
│   │   │   ├── person_image_validation.dart# Validation logic for person image extensions and byte sizes
│   │   │   └── try_on_image_compressor.dart# Pure Dart image orientation baker and 768px downscaler
│   │   │   └── try_on_service.dart         # Job submission orchestrator, anonymous auth, and asset fetcher
│   │   └── try_on_screen.dart              # Two-step VTON preparation screen and progress monitor
│   └── wishlist/
│       ├── models/
│       │   └── wishlist_item.dart          # WishlistItem model (productId, addedAt)
│       └── repositories/
│           └── wishlist_repository.dart    # Wishlist toggle and real-time IDs stream provider
└── shared/                                 # Reusable widgets and formatting utilities
    ├── format_inr.dart                     # Currency formatting helper for Indian Rupee values
    └── widgets/
        ├── brand_mark.dart                 # Application header icon and title lockup
        ├── catalogue_image.dart            # Network/SVG/Asset image switcher with placeholder fallbacks
        ├── category_chip.dart              # Interactive category selector card for horizontal lists
        ├── customer_navigation_bar.dart    # Legacy navigation bar
        ├── garment_card.dart               # Standardized apparel product card with Hero image
        ├── primary_button.dart             # Design token primary button
        ├── product_card.dart               # Reusable product card with discount badges
        └── section_heading.dart            # Section title row with optional trailing text action
```

### 2.2 Architecture Pattern
The project implements a **Feature-First Architecture** with distinct layers:
* **Presentation Layer:** State-aware widgets (`ConsumerWidget`, `ConsumerStatefulWidget`) consuming Riverpod providers and delegating events to controllers or repositories.
* **Domain / State Layer:** Riverpod 3.x `Notifier` and `NotifierProvider` classes (`TryOnFlowController`, `TryOnJobController`) managing business and asynchronous operations.
* **Data / Repository Layer:** Dedicated repositories (`AuthRepository`, `ProductRepository`, `TryOnService`) wrapping Firebase and HTTP networking clients.

**Consistency Analysis:**
* The separation of features (`admin`, `auth`, `catalog`, `home`, `results`, `try_on`) is clean and followed consistently across folder layouts.
* A minor architectural leak occurs in `ProductEditorScreen` and `AdminScreen`, where Firestore updates and Cloudinary uploads are triggered directly within widget methods rather than through dedicated ViewModel/Notifier controllers.

### 2.3 Application Entry Point & Initialization Flow
1. **Entry Point:** [lib/main.dart](file:///e:/SmartWear-main/lib/main.dart#L8) runs `main()`.
2. **Binding Initialization:** `WidgetsFlutterBinding.ensureInitialized()` is invoked synchronously.
3. **Firebase Setup:** `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` is called within a `try/catch` block. If `DefaultFirebaseOptions.currentPlatform` fails or configuration is missing, `firebaseReady` is flagged as `false`.
4. **Dependency Injection Setup:** `runApp()` wraps the app in a `ProviderScope`, overriding `firebaseReadyProvider` with the runtime boolean status.
5. **App Shell Creation:** `VirtualTryOnApp` in [lib/app.dart](file:///e:/SmartWear-main/lib/app.dart#L6) builds `MaterialApp.router` with `AppTheme.light` and binds `appRouterProvider`.
6. **Route Resolution:** `GoRouter` in [lib/core/router.dart](file:///e:/SmartWear-main/lib/core/router.dart#L17) checks `firebaseReadyProvider` and `authSessionProvider`:
   * If Firebase is uninitialized: Forces navigation to `/welcome`.
   * If user session is null: Allows public auth routes (`/welcome`, `/sign-in`, `/sign-up`, `/forgot-password`), redirecting any protected access to `/welcome`.
   * If authenticated as Admin: Redirects public auth routes to `/admin`, permitting access to `/admin` and `/admin/product`.
   * If authenticated as Customer: Redirects `/admin` routes back to `/`.

---

## 3. Dependencies

All package dependencies parsed directly from [pubspec.yaml](file:///e:/SmartWear-main/pubspec.yaml#L30-L57) and validated against [pubspec.lock](file:///e:/SmartWear-main/pubspec.lock):

| Package Name | Declared Version | Resolved Version | Classification | Codebase Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **`flutter`** | `sdk: flutter` | `0.0.0` | Core SDK | Underlying Flutter rendering, widget library, and gestures. |
| **`cupertino_icons`** | `^1.0.8` | `1.0.8` | UI / Icons | iOS-style iconography (supplemental to Material icons). |
| **`flutter_riverpod`** | `^3.4.3` | `3.4.3` | State / DI | App-wide dependency injection, asynchronous streams, and state management. |
| **`go_router`** | `^18.1.0` | `18.1.0` | UI / Routing | Declarative routing, URI query parameter handling, StatefulShellRoute, and auth guard redirects. |
| **`image_picker`** | `^1.2.4` | `1.2.4` | Hardware / UI | Native system dialog for Camera photo capture and Gallery image selection. |
| **`flutter_svg`** | `^2.3.0` | `2.3.0` | UI / Rendering | Parses and displays local vector apparel illustrations (`assets/garments/**/*.svg`). |
| **`firebase_core`** | `^5.0.0` | `5.0.0` | Backend / Core | Initializes the Firebase app and binds client credentials. |
| **`firebase_auth`** | `^7.0.0` | `7.0.0` | Backend / Auth | Manages customer/admin email-password auth and try-on anonymous sessions. |
| **`cloud_firestore`**| `^7.0.0` | `7.0.0` | Backend / Data | Real-time NoSQL database for products catalogue and try-on job queue. |
| **`image`** | `^4.12.0` | `4.12.0` | Logic / Media | Pure Dart image decoding, EXIF orientation baking, aspect-ratio downscaling to 768px, and JPEG encoding. |
| **`http`** | `^1.6.0` | `1.6.0` | Networking | Executes multipart POST uploads to Cloudinary API and streams binary result image bytes. |
| **`cached_network_image`** | `^3.4.1` | `3.4.1` | UI / Media | High-performance disk/memory network image caching with shimmer placeholders. |
| **`flutter_animate`** | `^4.5.2` | `4.5.2` | UI / Animation | Declarative micro-animations, fade/scale entries, and shimmer effects. |
| **`shimmer`** | `^3.0.0` | `3.0.0` | UI / Feedback | Smooth skeleton loading placeholder animations. |
| **`smooth_page_indicator`** | `^1.2.1` | `1.2.1` | UI / Carousel | Modern animated pagination indicators for carousels and product galleries. |
| **`google_fonts`** | `^6.2.1` | `6.2.1` | UI / Typography | Bold typography system providing Poppins (headings) and Inter (body text). |
| **`flutter_lints`** *(dev)* | `^6.0.0` | `6.0.0` | Quality / Tool | Enforces standard Dart/Flutter linting rules defined in `analysis_options.yaml`. |
| **`flutter_test`** *(dev)* | `sdk: flutter` | `0.0.0` | Testing | Widget, unit, and integration testing framework. |

---

## 4. State Management and Dependency Injection

### 4.1 Solution in Use
The application utilizes **Riverpod 3.x** (`flutter_riverpod: ^3.4.3`) without code generation. Providers are declared globally as static/top-level instances and read or observed through `WidgetRef` within `ConsumerWidget` or `ConsumerStatefulWidget`.

### 4.2 Comprehensive Provider Registry
| Provider Identifier | Type | Source File | Payload / Return Type | Lifetime & Description |
| :--- | :--- | :--- | :--- | :--- |
| `firebaseReadyProvider` | `Provider<bool>` | [firebase_setup.dart](file:///e:/SmartWear-main/lib/core/config/firebase_setup.dart#L3) | `bool` | Overridden at app launch in `main.dart`. Signals if Firebase initialized cleanly. |
| `appRouterProvider` | `Provider<GoRouter>` | [router.dart](file:///e:/SmartWear-main/lib/core/router.dart#L17) | `GoRouter` | Singleton router instance with dynamic redirect listenable bound to session. |
| `cloudinaryServiceProvider` | `Provider<CloudinaryService>` | [cloudinary_service.dart](file:///e:/SmartWear-main/lib/core/services/cloudinary_service.dart#L10) | `CloudinaryService` | Configured for product catalogue uploads (10 MB limit). Disposes client on teardown. |
| `tryOnCloudinaryServiceProvider` | `Provider<CloudinaryService>` | [cloudinary_service.dart](file:///e:/SmartWear-main/lib/core/services/cloudinary_service.dart#L21) | `CloudinaryService` | Configured for person try-on uploads (8 MB limit). Disposes client on teardown. |
| `firebaseAuthProvider` | `Provider<FirebaseAuth>` | [auth_repository.dart](file:///e:/SmartWear-main/lib/features/auth/auth_repository.dart#L4) | `FirebaseAuth` | Factory wrapper exposing `FirebaseAuth.instance`. |
| `authRepositoryProvider` | `Provider<AuthRepository>` | [auth_repository.dart](file:///e:/SmartWear-main/lib/features/auth/auth_repository.dart#L8) | `AuthRepository` | Repository managing authentication requests and token monitoring. |
| `authSessionProvider` | `StreamProvider<AuthSession?>` | [auth_repository.dart](file:///e:/SmartWear-main/lib/features/auth/auth_repository.dart#L12) | `AuthSession?` | Emits current user session (`uid`, `email`, `isAdmin`) on every ID token change. |
| `productRepositoryProvider` | `Provider<ProductRepository>` | [product_repository.dart](file:///e:/SmartWear-main/lib/features/catalog/repositories/product_repository.dart#L7) | `ProductRepository` | Data repository providing Firestore product CRUD and demo seeding. |
| `activeProductsProvider` | `StreamProvider<List<Product>>` | [product_repository.dart](file:///e:/SmartWear-main/lib/features/catalog/repositories/product_repository.dart#L14) | `List<Product>` | Real-time stream of all products where `isActive == true`, sorted alphabetically. |
| `adminProductsProvider` | `StreamProvider<List<Product>>` | [product_repository.dart](file:///e:/SmartWear-main/lib/features/catalog/repositories/product_repository.dart#L19) | `List<Product>` | Real-time stream of all products (active and inactive) for admin management. |
| `adminAccessProvider` | `FutureProvider<bool>` | [product_repository.dart](file:///e:/SmartWear-main/lib/features/catalog/repositories/product_repository.dart#L24) | `bool` | Asynchronously verifies if active user possesses the custom claim `admin: true`. |
| `personImagePickerProvider` | `Provider<PersonImagePicker>` | [try_on_flow_provider.dart](file:///e:/SmartWear-main/lib/features/try_on/providers/try_on_flow_provider.dart#L7) | `Future<XFile?> Function(ImageSource)` | Abstraction over `ImagePicker().pickImage`, injected for test mockability. |
| `tryOnFlowProvider` | `NotifierProvider<TryOnFlowController, TryOnFlowState>` | [try_on_flow_provider.dart](file:///e:/SmartWear-main/lib/features/try_on/providers/try_on_flow_provider.dart#L12) | `TryOnFlowState` | Holds staged `Garment?` and selected person `XFile?` before job submission. |
| `tryOnServiceProvider` | `Provider<TryOnService>` | [try_on_service.dart](file:///e:/SmartWear-main/lib/features/try_on/services/try_on_service.dart#L15) | `TryOnService` | Coordinates image compression, upload, job doc creation, and result fetching. |
| `tryOnJobProvider` | `NotifierProvider<TryOnJobController, TryOnJobState>` | [try_on_job_provider.dart](file:///e:/SmartWear-main/lib/features/try_on/providers/try_on_job_provider.dart#L10) | `TryOnJobState` | State machine governing active job submission, upload progress, Firestore streaming, and downloading. |
| `cartRepositoryProvider` | `Provider<CartRepository>` | [cart_repository.dart](file:///e:/SmartWear-main/lib/features/cart/repositories/cart_repository.dart) | `CartRepository` | Manages Firestore cart collection under `users/{uid}/cart/{itemId}`. |
| `cartItemsProvider` | `StreamProvider<List<CartItem>>` | [cart_repository.dart](file:///e:/SmartWear-main/lib/features/cart/repositories/cart_repository.dart) | `List<CartItem>` | Real-time stream of user cart items, resets on sign-out. |
| `cartCountProvider` | `Provider<int>` | [cart_repository.dart](file:///e:/SmartWear-main/lib/features/cart/repositories/cart_repository.dart) | `int` | Sum of item quantities in active user cart; feeds navigation badge. |
| `cartLinesProvider` | `Provider<List<CartLine>>` | [cart_repository.dart](file:///e:/SmartWear-main/lib/features/cart/repositories/cart_repository.dart) | `List<CartLine>` | Joins cart items with active products, flagging missing/inactive/out-of-stock items. |
| `wishlistRepositoryProvider` | `Provider<WishlistRepository>` | [wishlist_repository.dart](file:///e:/SmartWear-main/lib/features/wishlist/repositories/wishlist_repository.dart) | `WishlistRepository` | Manages Firestore wishlist subcollection under `users/{uid}/wishlist/{productId}`. |
| `wishlistIdsProvider` | `StreamProvider<Set<String>>` | [wishlist_repository.dart](file:///e:/SmartWear-main/lib/features/wishlist/repositories/wishlist_repository.dart) | `Set<String>` | Real-time set of product IDs favorited by the current user. |
| `addressRepositoryProvider` | `Provider<AddressRepository>` | [address_repository.dart](file:///e:/SmartWear-main/lib/features/addresses/repositories/address_repository.dart) | `AddressRepository` | Manages addresses under `users/{uid}/addresses/{addressId}` with batch default switching. |
| `addressesProvider` | `StreamProvider<List<Address>>` | [address_repository.dart](file:///e:/SmartWear-main/lib/features/addresses/repositories/address_repository.dart) | `List<Address>` | Real-time stream of delivery addresses for the active user. |
| `profileRepositoryProvider` | `Provider<ProfileRepository>` | [profile_repository.dart](file:///e:/SmartWear-main/lib/features/profile/repositories/profile_repository.dart) | `ProfileRepository` | Manages user profile document `users/{uid}` and initializes on first sign-in. |
| `userProfileProvider` | `StreamProvider<UserProfile?>` | [profile_repository.dart](file:///e:/SmartWear-main/lib/features/profile/repositories/profile_repository.dart) | `UserProfile?` | Real-time profile state for the active customer/admin. |
| `orderRepositoryProvider` | `Provider<OrderRepository>` | [order_repository.dart](file:///e:/SmartWear-main/lib/features/orders/repositories/order_repository.dart) | `OrderRepository` | Manages top-level `orders/{orderId}`, customer cancellations, and admin status updates. |
| `myOrdersProvider` | `StreamProvider<List<AppOrder>>` | [order_repository.dart](file:///e:/SmartWear-main/lib/features/orders/repositories/order_repository.dart) | `List<AppOrder>` | Real-time stream of orders placed by the current user. |
| `adminOrdersProvider` | `StreamProvider<List<AppOrder>>` | [order_repository.dart](file:///e:/SmartWear-main/lib/features/orders/repositories/order_repository.dart) | `List<AppOrder>` | Real-time stream of all system orders for admin fulfillment. |
| `productEditorControllerProvider` | `NotifierProvider<ProductEditorController, ProductEditorState>` | [product_editor_controller.dart](file:///e:/SmartWear-main/lib/features/admin/product_editor_controller.dart) | `ProductEditorState` | Manages multi-image upload progress, variant options, and transactional save. |

### 4.3 UI State Binding Pattern
* **Observing State:** Screens use `ref.watch(provider)` to re-render when values or streams update (e.g. `final products = ref.watch(activeProductsProvider)`).
* **Triggering Logic:** Buttons invoke `ref.read(provider.notifier).method()` for state mutators or `ref.read(repositoryProvider).method()` for direct actions.
* **Stream Handling:** Asynchronous collections are consumed via `.when(data: ..., loading: ..., error: ...)`.

### 4.4 Business Logic / Direct Service Call Leaks in Widgets
The redesign must decouple the following logic blocks currently embedded in presentation widgets:
1. **[ProductEditorScreen._uploadImage](file:///e:/SmartWear-main/lib/features/admin/product_editor_screen.dart#L110):** Direct interaction with image picker, Cloudinary upload service, progress calculation, and SnackBar alerts directly inside the widget state.
2. **[ProductEditorScreen._save](file:///e:/SmartWear-main/lib/features/admin/product_editor_screen.dart#L186):** Direct instantiation of `Product`, repository dispatch, admin permission double-check, and context popping within widget state.
3. **[AdminScreen._seed / _toggleActive / _delete](file:///e:/SmartWear-main/lib/features/admin/admin_screen.dart#L28-L96):** Async transaction calls and dialog handling embedded inside widget methods.
4. **[ResultScreen._loadHistory](file:///e:/SmartWear-main/lib/features/results/result_screen.dart#L20-L24):** Direct invocation of `ref.read(tryOnServiceProvider).listMyJobs()` stored in a local widget `Future<List<TryOnJobRecord>>? _historyRequest` instead of a Riverpod provider.
5. **[TryOnScreen._submit](file:///e:/SmartWear-main/lib/features/try_on/try_on_screen.dart#L94-L114):** Validation checks between staged garment and photo handled directly in widget rather than delegating to controller.

---

## 5. Navigation and Routing

### 5.1 Routing Engine
The app uses **GoRouter** (`go_router: ^18.1.0`) declared in [lib/core/router.dart](file:///e:/SmartWear-main/lib/core/router.dart#L17). Routing is declarative and URL/URI-driven.

### 5.2 Complete Route Inventory
| Route Path | Screen Widget | Shell Branch / Stack | Passed Arguments / Parameters | Auth Guard / Security Rules |
| :--- | :--- | :--- | :--- | :--- |
| **`/`** | `HomeScreen` | Shell Tab 0 (Home) | None | Publicly accessible if Firebase is ready. If session is null, redirected to `/welcome`. |
| **`/catalog`** | `CatalogScreen` | Shell Tab 1 (Categories) | Query params: `category` (string key), `search` (string) | Requires active session; otherwise redirected to `/welcome`. |
| **`/wishlist`** | `WishlistScreen` | Shell Tab 2 (Wishlist) | None | Placeholder screen (`AppEmptyState`). Requires active session. |
| **`/cart`** | `CartScreen` | Shell Tab 3 (Cart) | None | Placeholder screen (`AppEmptyState`). Requires active session. |
| **`/profile`** | `ProfileScreen` | Shell Tab 4 (Profile) | None | Requires active session; otherwise redirected to `/welcome`. |
| **`/welcome`** | `WelcomeScreen` | Outside Shell (Full-screen) | None | Public route. If authenticated, redirected to `/` (customer) or `/admin` (admin). |
| **`/sign-in`** | `AuthScreen(mode: AuthMode.signIn)` | Outside Shell (Full-screen) | None | Public route. If authenticated, redirected to `/` or `/admin`. |
| **`/sign-up`** | `AuthScreen(mode: AuthMode.signUp)` | Outside Shell (Full-screen) | None | Public route. If authenticated, redirected to `/` or `/admin`. |
| **`/forgot-password`** | `AuthScreen(mode: AuthMode.resetPassword)`| Outside Shell (Full-screen) | None | Public route. Reset link sent via email. |
| **`/garment/:id`** | `GarmentDetailScreen` | Outside Shell (Full-screen) | Path param: `:id` (String), `state.extra`: `Product` instance | If `state.extra is! Product`, falls back to rendering `CatalogScreen()`. Requires session. |
| **`/try-on`** | `TryOnScreen` | Outside Shell (Full-screen) | None (reads state from `tryOnFlowProvider`) | Requires active session; otherwise redirected to `/welcome`. |
| **`/results`** | `ResultScreen` | Outside Shell (Full-screen) | None (reads state from `tryOnJobProvider`) | Requires active session; otherwise redirected to `/welcome`. |
| **`/admin`** | `AdminScreen` | Outside Shell (Full-screen) | None | **Admin Guard:** `session.isAdmin == true`. Redirects non-admins to `/`. |
| **`/admin/product`** | `ProductEditorScreen` | Outside Shell (Full-screen) | `state.extra`: `Product?` (null for create, populated for edit)| **Admin Guard:** `session.isAdmin == true`. Redirects non-admins to `/`. |
| **`/admin/orders`** | `AdminOrdersScreen` | Outside Shell (Full-screen) | None | **Admin Guard:** `session.isAdmin == true`. Redirects non-admins to `/`. |
| **`/dev/gallery`** | `DevGalleryScreen` | Outside Shell (Full-screen) | None | Debug-only route (registered only when `kDebugMode == true`) displaying component design gallery. |

### 5.3 Navigation Shell Architecture (`AppShell`)
The primary navigation architecture is anchored by `StatefulShellRoute.indexedStack` wrapped in `AppShell` ([lib/features/shell/app_shell.dart](file:///e:/SmartWear-main/lib/features/shell/app_shell.dart)):
* **State Persistence:** Preserves scroll offsets and UI states when switching across all 5 bottom destinations.
* **5 Tabs:**
  * **Tab 0:** Home (`/`) — `Icons.storefront_outlined` / `Icons.storefront_rounded`
  * **Tab 1:** Categories (`/catalog`) — `Icons.grid_view_outlined` / `Icons.grid_view_rounded`
  * **Tab 2:** Wishlist (`/wishlist`) — `Icons.favorite_border_rounded` / `Icons.favorite_rounded`
  * **Tab 3:** Cart (`/cart`) — `Icons.shopping_bag_outlined` / `Icons.shopping_bag_rounded` with dynamic badge driven by `cartCountProvider`
  * **Tab 4:** Profile (`/profile`) — `Icons.person_outline_rounded` / `Icons.person_rounded`
* **Root Navigator:** All non-shell routes (`/garment/:id`, `/try-on`, `/results`, `/welcome`, `/sign-in`, `/sign-up`, `/forgot-password`, `/admin`, `/admin/product`, `/admin/orders`, `/dev/gallery`) specify `parentNavigatorKey: _rootNavigatorKey` to push over the shell, completely concealing the bottom bar.
* **Cart Navigation Architectural Decision (Option A):**
  `/cart` is strictly maintained as a branch tab inside `StatefulShellRoute.indexedStack` (Tab 3). Tapping the shopping bag from non-tab screens (e.g. `GarmentDetailScreen` header bag button, `HomeScreen` header bag button, or `Buy now`) must execute `context.go('/cart')` to switch to the shell branch rather than attempting `context.push('/cart')`. Pushing a shell branch route from the root navigator would attempt to duplicate the shell page on `_rootNavigatorKey`, violating Flutter's unique page key invariant (`!keyReservation.contains(key)` in `NavigatorState._debugCheckDuplicatedPageKeys()`). Option A preserves cart badge state, eliminates duplicate route definitions, and maintains clean navigation hierarchy.
* **Deprecated Component Retired:** The old non-indexed `CustomerNavigationBar` has been removed completely.

---

## 6. Screens Inventory

### 6.1 `WelcomeScreen`
* **File & Widget:** [lib/features/auth/auth_screens.dart](file:///e:/SmartWear-main/lib/features/auth/auth_screens.dart#L14) (`WelcomeScreen`, `ConsumerWidget`).
* **Purpose:** Initial onboarding splash and entry gate for unauthenticated users.
* **Data Sources:** Watches `firebaseReadyProvider`.
* **Actions & Triggers:**
  * "Sign in" button -> navigates to `/sign-in` via `context.go('/sign-in')`.
  * "Create an account" button -> navigates to `/sign-up` via `context.go('/sign-up')`.
* **Children & Components:** `_BrandWordmark`, `_EditorialHero` (displaying `daylight_dress.svg`), `FilledButton`, `OutlinedButton`.
* **States Handled:** `!firebaseReady` disables buttons and renders a warning banner.
* **Hardcoded Values:** MaxWidth constraint `440`, hero height `260`, color `Color(0xFFEAE4D9)`.

### 6.2 `AuthScreen` (Sign In, Sign Up, Password Reset)
* **File & Widget:** [lib/features/auth/auth_screens.dart](file:///e:/SmartWear-main/lib/features/auth/auth_screens.dart#L71) (`AuthScreen`, `ConsumerStatefulWidget`).
* **Purpose:** Handles user sign-in, account creation, and password reset workflows.
* **Data Sources:** Reads `authRepositoryProvider`, watches `firebaseReadyProvider`.
* **Actions & Triggers:**
  * Toggle password visibility icon.
  * Form submission button -> calls `authRepository.signIn`, `register`, or `sendPasswordReset`. On success, checks `refreshAdminClaim()` and redirects to `/admin` or `/`.
  * "Forgot password?" text button -> navigates to `/forgot-password`.
  * Mode switcher text button -> switches between `/sign-in` and `/sign-up`.
* **Children & Components:** `Form`, `TextFormField`, `FilledButton`, `_BrandWordmark`.
* **States Handled:** Form field validation errors, busy spinner inside button, `FirebaseAuthException` friendly error mapping via `_friendlyAuthError`.
* **Hardcoded Values:** Password minimum length 6, MaxWidth constraint `440`.

### 6.3 `ProfileScreen`
* **File & Widget:** [lib/features/auth/auth_screens.dart](file:///e:/SmartWear-main/lib/features/auth/auth_screens.dart#L286) (`ProfileScreen`, `ConsumerWidget`).
* **Purpose:** Displays user account details, role badge (Customer vs. Administrator), navigation shortcuts, and sign-out action.
* **Data Sources:** Watches `authSessionProvider`.
* **Actions & Triggers:**
  * "Sign out" button -> calls `authRepository.signOut()`, invalidates `authSessionProvider`, `adminAccessProvider`, and `adminProductsProvider`, and navigates to `/welcome`.
  * Navigation shortcuts -> pushes `/results`, `/catalog`, `/admin`, or `/admin/product`.
* **Children & Components:** `CircleAvatar`, `Chip`, `Card`, `ListTile`, `CustomerNavigationBar(selectedIndex: 3)` (hidden for admins).
* **States Handled:** Differentiates display based on `session.isAdmin`.
* **Hardcoded Values:** Avatar background `Color(0xFFE9E2D6)`, padding `24`.

### 6.4 `HomeScreen`
* **File & Widget:** [lib/features/home/home_screen.dart](file:///e:/SmartWear-main/lib/features/home/home_screen.dart#L13) (`HomeScreen`, `ConsumerWidget`).
* **Purpose:** Customer-first storefront featuring category chips and featured e-commerce picks; virtual try-on remains a secondary action.
* **Data Sources:** Watches `activeProductsProvider`.
* **Actions & Triggers:**
  * Promotional hero button -> navigates to `/catalog`.
  * Action labels ("All pieces", "See all") -> navigates to `/catalog`.
  * Category chips -> navigates to `/catalog?category=<key>`.
  * Garment cards -> pushes `/garment/<id>` passing `Product` in `extra`.
  * "Continue to try-on" button -> pushes `/try-on`.
  * AppBar actions -> pushes `/results` or `/profile`.
* **Children & Components:** `BrandMark`, `AppShell`, `_HeroPanel`, `SectionHeading`, `CategoryChip`, `ProductCardView`.
* **States Handled:** `activeProducts.when` loading indicator, error text, empty catalogue state.
* **Hardcoded Values:** Takes top 4 items for featured list (`items.take(4)`), hero height/decorations `Color(0xFFE8EEE7)`, `Color(0xFFD6E0D5)`.

### 6.5 `CatalogScreen`
* **File & Widget:** [lib/features/catalog/screens/catalog_screen.dart](file:///e:/SmartWear-main/lib/features/catalog/screens/catalog_screen.dart#L11) (`CatalogScreen`, `ConsumerStatefulWidget`).
* **Purpose:** Searchable and filterable catalogue displaying active garments in a 2-column grid.
* **Data Sources:** Watches `activeProductsProvider` and `firebaseReadyProvider`. Receives optional `initialCategory` and `initialSearch`.
* **Actions & Triggers:**
  * Search TextField input -> updates `_searchQuery` in local state.
  * Filter ChoiceChips -> toggles `_selectedCategory`.
  * Garment card tap -> pushes `/garment/<id>` passing `Product` as `extra`.
  * AppBar profile icon -> pushes `/profile`.
* **Children & Components:** `CustomScrollView`, `_FilterChip`, `_DemoDataNotice`, `_MessageSliver`, `GarmentCard`, `CustomerNavigationBar(selectedIndex: 1)`.
* **States Handled:** Loading indicator, offline/error sliver, empty query result sliver.
* **Hardcoded Values:** Grid crossAxisCount 2, childAspectRatio 0.66, notice background `Color(0xFFF5F1E8)`.

### 6.6 `GarmentDetailScreen`
* **File & Widget:** [lib/features/catalog/screens/garment_detail_screen.dart](file:///e:/SmartWear-main/lib/features/catalog/screens/garment_detail_screen.dart#L10) (`GarmentDetailScreen`, `ConsumerWidget`).
* **Purpose:** Displays a product image carousel, price block, variant selectors, quantity, details, and the two primary shopping actions.
* **Data Sources:** Receives `Product product` via constructor; watches the authenticated session and cart provider.
* **Actions & Triggers:**
  * "Add to cart" validates size, writes the selected variant and quantity to Firestore, and updates the shell badge.
  * "Buy now" writes the variant and navigates to `/cart`.
  * The compact image "Try" action selects a valid try-on garment or shows an unavailable toast.
* **Children & Components:** `_ImageCarousel`, `CatalogueImage`, `ChoiceChip`, `QuantityStepper`, `ExpansionTile`, sticky action bar.
* **States Handled:** Out-of-stock overlays and disabled actions, unavailable sizes, loading while adding, empty try-on image, and gallery zoom.
* **Seeded data:** The admin "Seed 10 demo products" action supplies sample sizes, stock, colours, brands, MRP values, and featured flags.

### 6.7 `TryOnScreen`
* **File & Widget:** [lib/features/try_on/try_on_screen.dart](file:///e:/SmartWear-main/lib/features/try_on/try_on_screen.dart#L16) (`TryOnScreen`, `ConsumerStatefulWidget`).
* **Purpose:** Virtual try-on staging workbench to pick a photo, inspect the selected garment, and trigger AI processing.
* **Data Sources:** Watches `tryOnFlowProvider`, `tryOnJobProvider`, and `firebaseReadyProvider`.
* **Actions & Triggers:**
  * Photo placeholder card -> opens modal bottom sheet for Camera or Gallery pick.
  * Photo replace / remove icons -> triggers pick or calls `removePersonImage()`.
  * "Choose from the collection" / "Change" button -> pushes `/catalog`.
  * "Generate Try-On" button -> validates inputs and calls `tryOnJobProvider.notifier.submit(...)`.
  * "Reconnect to this job" button -> calls `tryOnJobProvider.notifier.reconnect()`.
  * "Open result" button -> pushes `/results`.
* **Children & Components:** `_StepHeading`, `_PersonPhotoCard`, `_GarmentPhotoCard`, `_PrivacyNotice`, `_JobStatusNotice`, `_StatusNotice`, `LinearProgressIndicator`, `CustomerNavigationBar(selectedIndex: 2)`.
* **States Handled:** Photo picking spinner, upload percentage progress bar, queued/processing status indicators, error banners with reconnect/retry actions, rendered result preview.
* **Hardcoded Values:** Max photo size 15 MB, container height 218.

### 6.8 `ResultScreen`
* **File & Widget:** [lib/features/results/result_screen.dart](file:///e:/SmartWear-main/lib/features/results/result_screen.dart#L10) (`ResultScreen`, `ConsumerStatefulWidget`).
* **Purpose:** Full-screen render viewer for generated try-on imagery, job reconnection, and historical job review.
* **Data Sources:** Watches `tryOnJobProvider`; initiates `tryOnServiceProvider.listMyJobs()`.
* **Actions & Triggers:**
  * AppBar history icon -> triggers `_loadHistory()` which populates `_historyRequest`.
  * History list item tap -> calls `tryOnJobProvider.notifier.openJob(jobId)`.
  * "Reconnect to this job" -> calls `tryOnJobProvider.notifier.reconnect()`.
  * "Try another garment" / "Browse the collection" -> navigates to `/try-on` or `/catalog`.
* **Children & Components:** `Image.memory`, `_EmptyOrError`, `_HistoryPanel`, `CustomerNavigationBar(selectedIndex: 2)`.
* **States Handled:** `TryOnJobStatus` switch (`idle`, `uploading`, `pending`, `processing`, `done`, `error`), history loading/error/empty states.
* **Hardcoded Values:** History list padding 16, empty icon placeholder diameter 82.

### 6.9 `AdminScreen`
* **File & Widget:** [lib/features/admin/admin_screen.dart](file:///e:/SmartWear-main/lib/features/admin/admin_screen.dart#L12) (`AdminScreen`, `ConsumerStatefulWidget`).
* **Purpose:** Operations control panel featuring real-time business health summary cards, operational shortcuts, searchable/filterable product catalog, and multi-select bulk management.
* **Data Sources:** Watches `firebaseReadyProvider`, `adminAccessProvider`, `adminProductsProvider`, and `adminOrdersProvider`.
* **Summary Cards:** Total products, active listings, out-of-stock items, low stock alerts (variants with 1-2 units remaining), orders placed today, orders awaiting confirmation, and total orders. Tapping any card filters or navigates to the matching view.
* **Shortcuts:** Add product (`/admin/product`), View orders (`/admin/orders`), and Products List.
* **Products Table & Filtering:**
  * Search by product name, brand, SKU, or tags.
  * Multi-filters: Category dropdown, Status dropdown (All, Active, Inactive), Stock dropdown (All, In stock, Low stock, Out of stock), and Data type dropdown (All, Demo data, Real data).
  * Product rows: 48x48 thumbnail with `ProductInitialPlaceholder` (first letter on editorial gradient) when image is empty, name, brand, selling price, MRP, stock count summary, inline active switch, inline featured star toggle, and popup actions (Edit, Duplicate, Activate/Deactivate, Delete).
  * Multi-select mode: Select-all or per-item checkboxes with bulk actions bar: Bulk activate, Bulk deactivate, and Bulk delete (restricted strictly to demo products after typing "DELETE DEMO").
* **States Handled:** Uninitialized Firebase, admin access checking/denied, loading indicator, empty filter results, and error banners.

### 6.10 `ProductEditorScreen`
* **File & Widget:** [lib/features/admin/product_editor_screen.dart](file:///e:/SmartWear-main/lib/features/admin/product_editor_screen.dart#L18) (`ProductEditorScreen`, `ConsumerStatefulWidget`).
* **Purpose:** Structured catalog editor for adding new clothing items or modifying existing metadata, variant sizes, and Cloudinary photos.
* **Data Sources:** Receives optional `Product? product`; watches `adminAccessProvider`. Reads `productRepositoryProvider` and `productEditorControllerProvider`.
* **Sections:**
  1. **Basics:** Name, Brand, Category, Selling Price, MRP with auto-calculated discount percentage badge, and Description.
  2. **Sizes and Stock:** Variant size chips (XS, S, M, L, XL, XXL), individual inventory inputs per size, and live total stock counter.
  3. **Details:** Color swatches, tag chips, Active listing toggle, Featured collection toggle, and "Mark as demo product" switch (`isDemoData`).
  4. **Try-On:** Optional flat-lay try-on photo slot.
* **Create Product demo fill:** The "Fill with dummy data" action populates the form with realistic generic clothing titles, invented brands, valid price/MRP ranges, sizing, stock counts, colors, and tags. Images remain empty (`imageUrl: ''`, `images: []`), and the "Mark as demo product" switch is enabled.
* **Image Optionality:** Products can be saved without any images (`imageUrl: ''`, `images: []`). The photo section displays clear guidance: *"Add images later — images are optional. Products saved without images display a clean gradient initial placeholder across customer cards."* Image upload does not block saving.
* **Actions & Duplication:**
  * Inline form validation messages on required fields.
  * Save button is disabled with loading spinner while persisting.
  * AppBar Duplicate button creates `<name> (copy)` set as inactive and opens it in the editor.

### 6.11 `AdminOrdersScreen`
* **File & Widget:** [lib/features/admin/admin_orders_screen.dart](file:///e:/SmartWear-main/lib/features/admin/admin_orders_screen.dart) (`AdminOrdersScreen`, `ConsumerStatefulWidget`).
* **Purpose:** Order fulfillment and operations pipeline for reviewing customer orders and managing status lifecycles.
* **Data Sources:** Watches `adminOrdersProvider` and `adminAccessProvider`.
* **Status Filter Tabs:** `Placed`, `Confirmed`, `Shipped`, `Delivered`, `Cancelled`, `All`.
* **Order Cards:** Displays 8-character order code, relative creation time, customer name snapshot from delivery address, item quantity, total price, payment method badge (COD / Prepaid), and status pill.
* **Order Details Sheet:** Line item previews with variants and pricing, delivery address snapshot, complete price breakdown, and lifecycle action buttons.
* **Allowed Status Progression & Invariants:**
  * `placed` -> `confirmed`: Invokes atomic Firestore transaction executing inventory decrement per item size.
  * `confirmed` -> `shipped`: Advances order to shipping dispatch.
  * `shipped` -> `delivered`: Completes fulfillment.
  * Cancellation invariant: Firestore security rules restrict order cancellations strictly to customer-initiated cancels while in `placed` status. The admin UI enforces this by displaying *"Cancelled by customer only"* notice for placed orders.


---

## 7. Reusable Widgets and Design System

### 7.1 Shared Widgets Registry (`lib/shared/widgets/`)
| Component | Path | Constructor Parameters | Purpose |
| :--- | :--- | :--- | :--- |
| **`BrandMark`** | [brand_mark.dart](file:///e:/SmartWear-main/lib/shared/widgets/brand_mark.dart#L4) | `bool compact = false` | Renders the rounded brand icon and application typography lockup (`AppBrand.name`). |
| **`AppNetworkImage`** | [app_network_image.dart](file:///e:/SmartWear-main/lib/shared/widgets/app_network_image.dart) | `String imageUrl`, `String assetPath`, `BoxFit fit`, `double? width`, `double? height`, `BorderRadius? borderRadius`, `String? semanticsLabel`, `Widget? placeholder`, `Widget? errorWidget` | Multi-source image renderer: Cloudinary URL dynamic optimization (`f_auto,q_auto,w_<width>`), cached network image disk caching, shimmer loading placeholder, and SVG/PNG/Icon fallbacks. |
| **`CatalogueImage`** | [catalogue_image.dart](file:///e:/SmartWear-main/lib/shared/widgets/catalogue_image.dart#L5) | `String assetPath`, `String imageUrl`, `BoxFit fit`, `String? semanticsLabel` | Backwards-compatible wrapper delegating directly to `AppNetworkImage`. |
| **`ProductCard`** | [product_card.dart](file:///e:/SmartWear-main/lib/shared/widgets/product_card.dart) | `ProductCardData data`, `VoidCallback onTap`, `VoidCallback? onWishlistTap`, `VoidCallback? onTryOn`, `VoidCallback? onAddToCart` | Compact e-commerce card with deterministic peach/lavender tinting, Hero image, discount badge, brand, price breakdown, and compact Try on/Buy actions. |
| **`ProductCardSkeleton`** | [product_card_skeleton.dart](file:///e:/SmartWear-main/lib/shared/widgets/product_card_skeleton.dart) | None | Shimmer placeholder card matching `ProductCard` dimensions for catalogue grid loading. |
| **`GarmentCard`** | [garment_card.dart](file:///e:/SmartWear-main/lib/shared/widgets/garment_card.dart#L7) | `Garment garment`, `VoidCallback onTap` | Backwards-compatible wrapper delegating directly to `ProductCard`. |
| **`SectionHeader`** | [section_header.dart](file:///e:/SmartWear-main/lib/shared/widgets/section_header.dart) | `String title`, `String? actionLabel`, `VoidCallback? onAction`, `EdgeInsetsGeometry padding` | Section title row displaying bold Poppins headline and an optional right-aligned text button. |
| **`SectionHeading`** | [section_heading.dart](file:///e:/SmartWear-main/lib/shared/widgets/section_heading.dart#L4) | `String title`, `String? actionLabel`, `VoidCallback? onAction` | Backwards-compatible wrapper delegating directly to `SectionHeader`. |
| **`CategoryTile`** | [category_tile.dart](file:///e:/SmartWear-main/lib/shared/widgets/category_tile.dart) | `GarmentCategory category`, `IconData icon`, `VoidCallback onTap`, `bool isSelected` | 84px wide vertical icon-and-label tile for category discovery lists. |
| **`CategoryChip`** | [category_chip.dart](file:///e:/SmartWear-main/lib/shared/widgets/category_chip.dart#L5) | `GarmentCategory category`, `IconData icon`, `VoidCallback onTap` | Category chip styled with `AppColors` and `AppRadius` tokens. |
| **`PriceText`** | [price_text.dart](file:///e:/SmartWear-main/lib/shared/widgets/price_text.dart) | `double price`, `double? mrp`, `int? discountPercent`, `PriceTextSize size` | Standardized INR price display (`formatInr`) with strikethrough original MRP and discount percentage tag. |
| **`QuantityStepper`** | [quantity_stepper.dart](file:///e:/SmartWear-main/lib/shared/widgets/quantity_stepper.dart) | `int quantity`, `ValueChanged<int> onChanged`, `int min`, `int max` | Compact increment/decrement quantity control for shopping carts. |
| **`AppBadge`** | [app_badge.dart](file:///e:/SmartWear-main/lib/shared/widgets/app_badge.dart) | `String text`, `AppBadgeVariant variant` (`deal`, `sale`, `newBadge`, `success`, `custom`) | High-energy discount, deal, and promotional badge. |
| **`PrimaryButton`** | [primary_button.dart](file:///e:/SmartWear-main/lib/shared/widgets/primary_button.dart) | `String text`, `VoidCallback? onPressed`, `bool isLoading`, `IconData? icon`, `PrimaryButtonVariant variant` | Themed button with animated loading indicator and filled/tonal/outlined variants. |
| **`AppEmptyState`** | [app_empty_state.dart](file:///e:/SmartWear-main/lib/shared/widgets/app_empty_state.dart) | `String title`, `String message`, `IconData icon`, `String? actionLabel`, `VoidCallback? onAction` | Clean empty state placeholder for catalogues, wishlists, and carts. |
| **`AppErrorState`** | [app_error_state.dart](file:///e:/SmartWear-main/lib/shared/widgets/app_error_state.dart) | `String message`, `String? title`, `VoidCallback? onRetry` | User-friendly error message card with retry action. |
| **Editorial widgets** | [lib/shared/widgets/editorial/](file:///e:/SmartWear-main/lib/shared/widgets/editorial/) | `HairlineGrid`, `GlowHeadline`, `EyebrowLabel`, `GlowOrb`, `StageBackground` | Lightweight hero-only editorial effects and the dark try-on stage. |

### 7.2 Design System & Tokens
The design system is partitioned into modular token files under [lib/core/theme/](file:///e:/SmartWear-main/lib/core/theme/):
* **Colors (`app_colors.dart`):**
  * `canvas`/`surface` = `#FFFFFF`, `surfaceVariant` = `#F4F1F8`, and `line` = `#ECE8F0`
  * `ink` = `#1E1530`, `muted` = `#6D6679`
  * `plum` = `#3A0F34`, `plumSoft` = `#5A2A52`, `plumTint` = `#EFE3EC`
  * `brandPink`/`brandOrange` = `#EB3B6E`/`#F9A11B`; `heroYellow`/`heroOrange` = `#FFB81C`/`#F59E0B`
  * `peach`/`lavender` = `#FDEBD3`/`#EDE9FB`; `cta` = `#FFA81F`; badges and savings use accessible red/green tokens.
  * `stage` = `#160D18`, `stageGlow` = `#7B2D6E`
  * `accent` remains an alias for `plum`; `deal` remains an alias for `amber` for compatibility.
  * `success` = `Color(0xFF1F9D55)` (Purchase confirmations and success status)
  * `error` = `Color(0xFFD93025)` (Validation alerts and failed requests)
* **Spacing (`app_spacing.dart`):** 4 (`xxs`), 8 (`xs`), 12 (`sm`), 16 (`md`), 20 (`lg`), 24 (`xl`), 32 (`xxl`).
* **Radii (`app_radius.dart`):** 8 (`sm`), 12 (`md`), 16 (`lg`), 24 (`xl`), 999 (`full`).
* **Typography (`app_text_styles.dart`):**
  * Headings: **Poppins** (`GoogleFonts.poppins`) with tight line heights and bold weights.
  * Body: **Inter** (`GoogleFonts.inter`) with high legibility for apparel titles, specs, and pricing.
* **Component Styling (`app_theme.dart`):** Unified Material 3 `ThemeData` configuring AppBar, filled/outlined/text buttons, text fields, cards, bottom sheets, dialogs, snackbars, and navigation bar. Backwards-compatible aliases (`AppTheme.ink`, `AppTheme.accent`, etc.) are preserved.
* **Gradients:** `AppGradients.brandGradient`, `heroGradient`, `cardPeach`, and `cardLavender` provide the reference-inspired accents without third-party assets. Card tint is selected from a stable product-id hash.
* **Commerce errors:** `FirestoreErrorMapper` maps permission, index, availability, and not-found failures to retryable user-facing messages without logging personal data.
* **Brand Identity (`app_brand.dart`):** Centralized `AppBrand.name = 'Street Style Store'` and tagline `'Trend-driven fashion at prices you love'`.

### 7.3 Zero Raw Color Literals In UI Code
All raw `Color(0x...)` literals previously scattered across widget trees have been migrated to semantic tokens in `AppColors`:
* Container and placeholder backgrounds -> `AppColors.surfaceVariant` / `AppColors.surface`
* Hero circles and action bubbles -> `AppColors.accentLight` / `AppColors.surfaceVariant`
* Category chips and demo banners -> `AppColors.surfaceVariant` / `AppColors.surface`
* Error notices and warnings -> `AppColors.errorLight` / `AppColors.warningLight`
* Enforced rule: **No raw `Color(0x...)` literals outside `app_colors.dart`.**


### 7.4 Assets Inventory
Configured in [pubspec.yaml](file:///e:/SmartWear-main/pubspec.yaml#L69-L74):
```text
assets/
└── garments/
    ├── dresses/
    │   ├── daylight_dress.svg              # Used by demo-midi-dress and WelcomeScreen hero
    │   └── garden_dress.svg                # Fallback vector artwork
    ├── shirts/
    │   ├── linen_shirt.svg                 # Fallback vector artwork
    │   └── oxford_shirt.svg                # Used by demo-oxford-shirt and demo-linen-overshirt
    ├── trousers/
    │   ├── straight_trouser.svg            # Used by demo jeans, trousers, cargo-pants
    │   └── wide_trouser.svg                # Fallback vector artwork
    └── tshirts/
        ├── everyday_tee.svg                # Used by demo-everyday-tee, hoodies, jackets
        └── ribbed_tee.svg                  # Used by demo-knit-top
```

### 7.5 Responsiveness & Layout Handling
* Form containers enforce `BoxConstraints(maxWidth: 440)` for comfortable phone sizing.
* Product grids use fixed `crossAxisCount: 2`. On larger screens (tablets/foldables), items will stretch aggressively without adaptive breakpoint scaling.
* There is no adaptive tablet navigation rail or drawer; only `CustomerNavigationBar`.

---

## 8. Data Layer: Cloud Firestore

### 8.1 Collections and Document Schemas

#### 1. Collection: `products`
Path: `/products/{productId}`  
Represents apparel listings in the catalogue.

| Field Name | Type | Required | Description & Validation Rules |
| :--- | :--- | :--- | :--- |
| `name` | `string` | Yes | 1 to 120 characters. |
| `price` | `number` | Yes | Finite number strictly greater than 0. |
| `category` | `string` | Yes | Must be one of: `tshirts`, `shirts`, `jeans`, `trousers`, `dresses`, `hoodies`, `jackets`, `cargo-pants`. |
| `description` | `string` | Yes | 1 to 2,000 characters. |
| `imageUrl` | `string` | Yes | 0 to 2,048 characters. Empty string or matches `https?://.+`. |
| `rating` | `number` | Yes | Number from 0.0 to 5.0. |
| `reviewCount` | `int` | Yes | Non-negative integer. |
| `isActive` | `bool` | Yes | Boolean flag controlling visibility to regular customers. |
| `isDemoData` | `bool` | Yes | Boolean flag indicating whether ratings are sample demo values. |
| `cloudinaryPublicId`| `string` | Yes | Up to 255 characters. Public asset identifier in Cloudinary. |
| `createdAt` | `timestamp` | Yes | Written via `FieldValue.serverTimestamp()`. Immutable after create. |
| `updatedAt` | `timestamp` | Yes | Written via `FieldValue.serverTimestamp()`. Updated on edits. |
| `images` | `list<string>` | No | At most 8 HTTPS URLs (or empty strings). Primary image is `images.first` when present. |
| `mrp` | `number` | No | Greater than 0 and >= `price`. |
| `discountPercent` | `int` | No | Range 0 to 90. |
| `sizes` | `list<string>` | No | At most 12 size codes (each <= 10 chars). |
| `stockBySize` | `map<string,int>` | No | Variant inventory count per size code. |
| `colors` | `list<string>` | No | At most 12 color names. |
| `brand` | `string` | No | Brand label (<= 80 chars). |
| `tags` | `list<string>` | No | At most 20 searchable tags. |
| `isFeatured` | `bool` | No | Featured product flag on storefront. |
| `tryOnImageUrl` | `string` | No | Optional flat-lay garment URL for try-on (<= 2048 chars). |
| `tryOnPublicId` | `string` | No | Optional Cloudinary public ID for try-on (<= 255 chars). |
| `gender` | `string` | No | `men`, `women`, or `unisex`; defaults to `unisex`. |
| `subCategory` | `string` | No | Optional style subtype; defaults to an empty string. |
| `sku` | `string` | No | Product SKU; defaults to an empty string. |
| `material` | `string` | No | Material label; defaults to an empty string. |
| `fabricCare` | `list<string>` | No | At most 6 care instructions; defaults to an empty list. |
| `fit` | `string` | No | `Regular`, `Slim`, `Oversized`, or `Relaxed`; defaults to `Regular`. |
| `pattern` | `string` | No | `Solid`, `Printed`, `Striped`, `Checked`, or `Embroidered`; defaults to `Solid`. |
| `sleeveLength` | `string` | No | `Full`, `Half`, `Sleeveless`, or `Not applicable`; defaults to `Not applicable`. |
| `neckType` | `string` | No | `Round`, `V-neck`, `Collar`, or `Not applicable`; defaults to `Not applicable`. |
| `occasion` | `list<string>` | No | Up to 6 values from `Casual`, `Party`, `Festive`, `Office`, `Sports`; defaults to an empty list. |
| `highlights` | `list<string>` | No | Up to 6 short bullets; defaults to an empty list. |
| `specifications` | `map<string,string>` | No | Up to 20 detail entries; defaults to an empty map. |
| `countryOfOrigin` | `string` | No | Country label; defaults to `India`. |
| `returnDays` | `int` | No | Return window from 0 to 60 days; defaults to 14. |
| `codAvailable` | `bool` | No | Cash-on-delivery availability; defaults to `true`. |
| `deliveryMinDays` | `int` | No | Minimum estimate from 1 to 30 days; defaults to 3. |
| `deliveryMaxDays` | `int` | No | Maximum estimate from `deliveryMinDays` to 30 days; defaults to 6. |
| `offers` | `list<string>` | No | Up to 6 short offer labels; defaults to an empty list. |
| `reviewsSample` | `list<{name:string, rating:number, comment:string, date:string}>` | No | Up to 3 dummy reviews; defaults to an empty list. |

> [!NOTE]
> **Schema Strictness & Backward Compatibility:** [firestore.rules](file:///e:/SmartWear-main/firebase/firestore.rules) preserves all required legacy keys and allows the new optional fields in `keys().hasOnly(...)`. Documents created prior to this prompt parse and update seamlessly without schema errors.

#### 2. Collection: `users`
Path: `/users/{uid}`  
User profile document.

| Field Name | Type | Required | Description |
| :--- | :--- | :--- | :--- |
| `name` | `string` | No | Up to 100 characters. |
| `phone` | `string` | No | Up to 20 characters. |
| `photoUrl` | `string` | No | Up to 2048 characters. |
| `createdAt` | `timestamp` | Yes | Creation timestamp. |

#### 3. Subcollection: `users/{uid}/cart`
Path: `/users/{uid}/cart/{itemId}`  
Deterministic ID: `{productId}_{size}_{color}` (sanitized alphanumeric and dashes).

| Field Name | Type | Required | Validation |
| :--- | :--- | :--- | :--- |
| `id` | `string` | Yes | Matches document ID. |
| `productId` | `string` | Yes | Non-empty product ID. |
| `size` | `string` | Yes | Up to 10 characters. |
| `color` | `string` | Yes | Up to 50 characters. |
| `qty` | `int` | Yes | Integer between 1 and 10. |

#### 4. Subcollection: `users/{uid}/wishlist`
Path: `/users/{uid}/wishlist/{productId}`  

| Field Name | Type | Required | Validation |
| :--- | :--- | :--- | :--- |
| `productId` | `string` | Yes | Non-empty product ID. |
| `addedAt` | `timestamp` | Yes | Server timestamp when favorited. |

#### 5. Subcollection: `users/{uid}/addresses`
Path: `/users/{uid}/addresses/{addressId}`  

| Field Name | Type | Required | Validation |
| :--- | :--- | :--- | :--- |
| `id` | `string` | Yes | Matches document ID. |
| `name` | `string` | Yes | 1 to 100 characters. |
| `phone` | `string` | Yes | Matches `^[0-9]{10}$`. |
| `line1` | `string` | Yes | 1 to 200 characters. |
| `line2` | `string` | No | Up to 200 characters. |
| `city` | `string` | Yes | 1 to 100 characters. |
| `state` | `string` | Yes | 1 to 100 characters. |
| `pincode` | `string` | Yes | Matches `^[0-9]{6}$`. |
| `isDefault` | `bool` | Yes | Single default enforced in repository batches. |

#### 6. Collection: `orders`
Path: `/orders/{orderId}`  
Top-level order documents.

| Field Name | Type | Permissions | Description & Validation |
| :--- | :--- | :--- | :--- |
| `id` | `string` | Created by customer | Unique order identifier. |
| `uid` | `string` | Created by customer | Matches `request.auth.uid`. |
| `items` | `list<map>` | Created by customer | List of 1 to 20 item snapshots (`productId`, `name`, `price`, `size`, `color`, `qty`, `imageUrl`). |
| `address` | `map` | Created by customer | Snapshot of delivery address fields. |
| `subtotal` | `number` | Created by customer | Sum of line prices. |
| `shipping` | `number` | Created by customer | Shipping fee. |
| `total` | `number` | Created by customer | Must equal `subtotal + shipping`. |
| `paymentMethod`| `string` | Created by customer | Must be `'cod'` or `'online_demo'`. |
| `status` | `string` | Updated by admin / user | `'placed'`, `'confirmed'`, `'shipped'`, `'delivered'`, `'cancelled'`. Customer can only cancel when currently `'placed'`. |
| `createdAt` | `timestamp` | Created by customer | Set to `request.time`. |
| `updatedAt` | `timestamp` | Updated by admin / user | Set to `request.time`. |

#### 7. Collection: `tryon_jobs`
Path: `/tryon_jobs/{jobId}`  
Represents queued and processed virtual try-on inference requests.

| Field Name | Type | Creator | Description & Validation Rules |
| :--- | :--- | :--- | :--- |
| `uid` | `string` | Flutter | Firebase Auth UID of the creator (`request.auth.uid`). |
| `status` | `string` | Flutter / Worker | Must be `'pending'` on client creation. Worker transitions to `'processing'`, `'done'`, or `'error'`. |
| `person_url` | `string` | Flutter | Must match `^https://res\.cloudinary\.com/swffcbyf/image/upload/(v[0-9]+/)?<person_public_id>\.jpg$`. |
| `person_public_id` | `string` | Flutter | Regex: `^[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)*$`. |
| `garment_url` | `string` | Flutter | Must match `^https://res\.cloudinary\.com/swffcbyf/image/upload/(v[0-9]+/)?<garment_public_id>\.jpg$`. |
| `garment_public_id`| `string` | Flutter | Regex: `^[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)*$`. |
| `category` | `string` | Flutter | FASHN model category: `'tops'`, `'bottoms'`, or `'one-pieces'`. |
| `garment_photo_type`| `string` | Flutter | Must be `'model'` or `'flat-lay'` (code sends `'flat-lay'`). |
| `num_timesteps` | `int` | Flutter | Must be in `[20, 30, 40, 50]` (code sends `20`). |
| `guidance_scale` | `number` | Flutter | Must equal `1.5`. |
| `seed` | `int` | Flutter | Integer between 0 and 2,147,483,647 (code sends `42`). |
| `segmentation_free`| `bool` | Flutter | Must equal `true`. |
| `created_at` | `timestamp` | Flutter | Written via `FieldValue.serverTimestamp()`. Must equal `request.time`. |
| `started_at` | `timestamp` | Worker | Timestamp when worker claims job. |
| `finished_at` | `timestamp` | Worker | Timestamp when job completes or fails. |
| `result_url` | `string` | Worker | HTTPS URL of generated output on Cloudinary. |
| `result_public_id` | `string` | Worker | Public asset identifier of output on Cloudinary. |
| `seconds` | `number` | Worker | Elapsed inference duration in seconds. |
| `device` | `string` | Worker | Inference execution hardware (`'cuda'` or `'cpu'`). |
| `error` | `string` | Worker | Error summary message if status is `'error'`. |

#### 8. Collection: `tryon_worker_locks`
Path: `/tryon_worker_locks/{lockId}`  
Holds the worker lease (`owner`, `expires_at`). Client access is denied (`allow read, write: if false;`).

### 8.2 Firestore Operations & Queries
* **Active Products Watch:** [ProductRepository.watchActiveProducts](file:///e:/SmartWear-main/lib/features/catalog/repositories/product_repository.dart#L40) runs `_products.where('isActive', isEqualTo: true).snapshots()`. Sorted in-memory by name.
* **All Products Watch:** [ProductRepository.watchAllProducts](file:///e:/SmartWear-main/lib/features/catalog/repositories/product_repository.dart#L45) runs `_products.snapshots()`. Sorted in-memory by name.
* **Product Mutations:** [ProductRepository](file:///e:/SmartWear-main/lib/features/catalog/repositories/product_repository.dart#L69-L104) executes `createProduct`, `updateProduct`, `setProductActive`, and `deleteProduct`.
* **Demo product deletion:** The admin products list filters by Demo and bulk deletion only removes products with `isDemoData == true` after the owner types `DELETE DEMO`.
* **Dummy storefront data:** The seed includes sizes, stock, colours, brands, tags, and MRP values. Media URLs and licensing notes are documented in [MEDIA_LICENSES.md](../legal/MEDIA_LICENSES.md).
* **Cart & Wishlist Operations:** Document-level reads, writes, and deletions under `users/{uid}/cart` and `users/{uid}/wishlist`.
* **Address Batch Management:** Default address switching uses `WriteBatch` to atomically mark previous default as false and target as true.
* **Stock Decrement Transaction:** When an admin marks an order as `confirmed`, [OrderRepository.updateStatus](file:///e:/SmartWear-main/lib/features/orders/repositories/order_repository.dart) runs a Firestore transaction checking current `stockBySize` for all items and decrementing atomically, aborting if stock is insufficient.
* **Submit Try-On Job:** [TryOnService.submit](file:///e:/SmartWear-main/lib/features/try_on/services/try_on_service.dart#L83) calls `_jobs.doc().set(...)`.
* **Watch Active Job:** [TryOnService.watch](file:///e:/SmartWear-main/lib/features/try_on/services/try_on_service.dart#L150) streams `_jobs.doc(jobId).snapshots()`.
* **User History Query:** [TryOnService.listMyJobs](file:///e:/SmartWear-main/lib/features/try_on/services/try_on_service.dart#L162) calls `_jobs.where('uid', isEqualTo: user.uid).get(source: Source.server)`. Sorted in-memory descending by `created_at`.

### 8.3 Security Rules & Indexing Summary
* **Rules Enforcement:** [firestore.rules](file:///e:/SmartWear-main/firebase/firestore.rules) guarantees:
  * Product read access is open for active products; inactive reads and all writes/deletes require custom claim `request.auth.token.admin == true`.
  * User profile, cart, wishlist, and addresses subcollections are owner-only (`request.auth.uid == uid`).
  * Orders creation requires `uid == request.auth.uid`, `status == 'placed'`, valid item snapshot list, and `total == subtotal + shipping`.
  * Orders cancellation is restricted to owner and only while `status == 'placed'`. Admin may update `status` and `updatedAt`.
  * Try-on job rules and worker locks remain unmodified byte-for-byte.
* **Composite Indexes:** Documented in [firestore.indexes.json](file:///e:/SmartWear-main/firebase/firestore.indexes.json):
  * Collection `orders`: `uid` ASCENDING, `createdAt` DESCENDING.

### 8.4 Rules Changes
1. **`products` collection:**
   * Preserved all 12 required keys (`name`, `price`, `category`, `description`, `imageUrl`, `rating`, `reviewCount`, `isActive`, `isDemoData`, `cloudinaryPublicId`, `createdAt`, `updatedAt`).
   * Added optional fields in `keys().hasOnly(...)`: `images`, `mrp`, `discountPercent`, `sizes`, `stockBySize`, `colors`, `brand`, `tags`, `isFeatured`, `tryOnImageUrl`, `tryOnPublicId`.
   * Enforced validation: `images` list of <= 8 strings, `mrp > 0` and `>= price`, `discountPercent` int 0 to 90, `sizes` list of <= 12 strings, `stockBySize` map, `colors` list of <= 12, `brand` <= 80 chars, `tags` list of <= 20, `isFeatured` bool, `tryOnImageUrl` <= 2048 chars, `tryOnPublicId` <= 255 chars.
2. **`users/{uid}` profile:**
   * Owner-only read/write (`request.auth.uid == uid`).
   * Keys limited to `name`, `phone`, `photoUrl`, `createdAt`.
3. **`users/{uid}/cart/{itemId}`:**
   * Owner-only access.
   * `qty` bounded between 1 and 10. Document ID matches `{productId}_{size}_{color}` format.
4. **`users/{uid}/wishlist/{productId}`:**
   * Owner-only access. Keys: `productId`, `addedAt`.
5. **`users/{uid}/addresses/{id}`:**
   * Owner-only access. Strict regex enforcement for `phone` (`^[0-9]{10}$`) and `pincode` (`^[0-9]{6}$`).
6. **`orders/{orderId}`:**
   * Creation strictly requires authenticated owner, `status == 'placed'`, `total == subtotal + shipping`, valid payment methods (`cod`, `online_demo`).
   * Admin status updates permitted. Customer cancellation permitted ONLY when current status is `placed`. Delete is denied.
   * Documented stock decrement decision: stock is decremented during admin confirmation transaction.

---

## 9. Data Layer: Cloudinary

### 9.1 Configuration
Specified in [lib/core/config/cloudinary_config.dart](file:///e:/SmartWear-main/lib/core/config/cloudinary_config.dart#L1):
* **Cloud Name:** `swffcbyf`
* **Upload Preset:** `smartwear_products` (Unsigned preset)
* **Preset Configuration:** Disallows custom public IDs; Cloudinary assigns unique public IDs.
* **Byte Limits:**
  * Original selection cap: `30 MB` (`30 * 1024 * 1024`)
  * Product image upload cap: `10 MB` (`10 * 1024 * 1024`)
  * Try-on image upload cap: `8 MB` (`8 * 1024 * 1024`)
  * Try-on result download cap: `8 MB` (`8 * 1024 * 1024`)
* **Credentials:** No API secret is included in Flutter or the Python worker. All operations use unsigned endpoints.

### 9.2 Image Upload Locations & Field Mappings
1. **Product Images:** Uploaded in [ProductEditorScreen._uploadImage](file:///e:/SmartWear-main/lib/features/admin/product_editor_screen.dart#L110) using `uploadProductImage(file: file, onProgress: ...)`.
   * **Target:** POST `https://api.cloudinary.com/v1_1/swffcbyf/image/upload` with preset `smartwear_products`.
   * **Persistence:** Resulting `secureUrl` and `publicId` are saved to Firestore collection `products` in fields `imageUrl` and `cloudinaryPublicId`.
2. **Person Photos:** Uploaded in [TryOnService.submit](file:///e:/SmartWear-main/lib/features/try_on/services/try_on_service.dart#L96) using `uploadJpegBytes(bytes: compressed, filename: 'tryon_${job.id}_person.jpg')`.
   * **Target:** POST `https://api.cloudinary.com/v1_1/swffcbyf/image/upload` with preset `smartwear_products`.
   * **Persistence:** Resulting `secureUrl` and `publicId` are saved to Firestore collection `tryon_jobs` in fields `person_url` and `person_public_id`.
3. **Try-On Results:** Uploaded in [tryon_worker.py:upload_result_to_cloudinary](file:///e:/SmartWear-main/backend/tryon_worker/tryon_worker.py#L232) using multipart POST with preset `smartwear_products`.
   * **Persistence:** Resulting URL and public ID are saved to Firestore collection `tryon_jobs` in fields `result_url` and `result_public_id`.

### 9.3 Display & Client Caching
* **Display Mechanism:** Catalogue cards use [CatalogueImage](file:///e:/SmartWear-main/lib/shared/widgets/catalogue_image.dart) wrapping `CachedNetworkImage` with custom shimmer loaders and error fallbacks.
* **Transformations:** Cloudinary URLs use optimized delivery parameters (`f_auto`, `q_auto`, responsive width constraints `w_...`) for bandwidth conservation and responsive rendering.
* **Caching:**
  * Network catalogue images use persistent disk and memory caching via `cached_network_image`.
  * Generated try-on results are downloaded via [TryOnService.fetchResult](file:///e:/SmartWear-main/lib/features/try_on/services/try_on_service.dart#L188) and cached in an in-memory map: `Map<String, Uint8List> _resultCache`.

---

## 10. Virtual Try-On Feature

### 10.1 End-to-End Workflow
1. **Garment Staging:** The user selects a product in `CatalogScreen` or `GarmentDetailScreen`. Tapping "Select this garment" calls `TryOnFlowController.selectGarment(garment)` and navigates to `/try-on`.
2. **Photo Acquisition:** In `TryOnScreen`, the user selects "Add a photo of yourself", choosing Camera or Gallery.
3. **Client Validation:** [validatePersonImage](file:///e:/SmartWear-main/lib/features/try_on/services/person_image_validation.dart#L4) ensures the image has extension `jpg`, `jpeg`, `png`, or `webp` and does not exceed 15 MB.
4. **Compression & Formatting:** [compressTryOnImage](file:///e:/SmartWear-main/lib/features/try_on/services/try_on_image_compressor.dart#L19) decodes the image, bakes orientation from EXIF metadata, resizes the longest edge to 768px (using average interpolation), and re-encodes to JPEG at quality 85.
5. **Anonymous Authentication:** `TryOnService.ensureSignedIn` signs the user in anonymously if no session exists.
6. **Cloudinary Upload:** The compressed JPEG is posted to Cloudinary's unsigned preset. The returned HTTPS URL is validated against the regex contract.
7. **Job Creation:** A document in `tryon_jobs` is created with status `'pending'`, storing person and garment Cloudinary URLs, public IDs, and model parameters (`num_timesteps: 20`, `guidance_scale: 1.5`, `seed: 42`, `segmentation_free: true`).
8. **Real-time Monitoring:** `TryOnJobController` listens to the Firestore document stream and starts a 45-minute safety timeout.
9. **Worker Execution:**
   * A Python worker running FASHN VTON 1.5 listens to `tryon_jobs` where `status == 'pending'`.
   * Acquires a transactional lock in `tryon_worker_locks/fashn_vton`.
   * Updates job status to `'processing'` with `started_at: SERVER_TIMESTAMP`.
   * Downloads person and garment images from Cloudinary.
   * Runs model inference.
   * Encodes result as JPEG (quality 92) and uploads to Cloudinary.
   * Updates job status to `'done'`, writing `result_url` and `result_public_id`.
10. **Result Retrieval:** Flutter receives the Firestore update, fetches result bytes over HTTP, stores them in memory, and renders `Image.memory`.

### 10.2 Service & Model Execution Details
* **Inference Model:** FASHN VTON 1.5 (`TryOnPipeline`).
* **Category Mapping:**
  * `tshirts`, `shirts`, `hoodies`, `jackets` -> `'tops'`
  * `jeans`, `trousers`, `cargoPants` -> `'bottoms'`
  * `dresses` -> `'one-pieces'`
* **Concurrency:** The Python worker processes **one job at a time** using an in-memory queue and lease heartbeat to prevent VRAM exhaustion.

### 10.3 Permissions
* **Android:** [AndroidManifest.xml](file:///e:/SmartWear-main/android/app/src/main/AndroidManifest.xml) declares `android.permission.INTERNET` and `android.permission.CAMERA`.
* Camera and Gallery access are triggered via `image_picker`.

### 10.4 Sequence Diagram
```mermaid
sequenceDiagram
    autonumber
    actor User as Customer / User
    participant App as Flutter Mobile App
    participant Auth as Firebase Auth
    participant Cloud as Cloudinary API
    participant DB as Cloud Firestore
    participant Worker as FASHN VTON Worker

    User->>App: Pick personal photo & select garment
    App->>App: Compress photo (max 768px, JPEG 85)
    App->>Auth: ensureSignedIn() (Anonymous if needed)
    Auth-->>App: User session (UID)
    
    App->>Cloud: POST /image/upload (smartwear_products)
    Cloud-->>App: Return secure_url & public_id
    
    App->>DB: Create /tryon_jobs/{jobId} (status: "pending")
    App->>DB: Listen to /tryon_jobs/{jobId} snapshot
    
    Worker->>DB: Listen to pending jobs & claim lock
    Worker->>DB: Transaction: update status = "processing"
    DB-->>App: Snapshot update (status: "processing")
    App->>User: UI displays "Putting your look together…"
    
    Worker->>Cloud: GET person_url & garment_url
    Cloud-->>Worker: Image binary data
    Worker->>Worker: Run FASHN VTON 1.5 inference
    Worker->>Cloud: Upload result JPEG
    Cloud-->>Worker: Return result_url & result_public_id
    
    Worker->>DB: Update job: status = "done", result_url
    DB-->>App: Snapshot update (status: "done")
    
    App->>Cloud: GET result_url
    Cloud-->>App: Image bytes
    App->>User: Render try-on image in UI
```

---

## 11. Models and Business Logic

### 11.1 Model Inventory
* **`Product`** ([product.dart](file:///e:/SmartWear-main/lib/features/catalog/models/product.dart)): Core Firestore document entity. Extended with backward-compatible optional fields: `images`, `mrp`, `discountPercent`, `sizes`, `stockBySize`, `colors`, `brand`, `tags`, `isFeatured`, `tryOnImageUrl`, `tryOnPublicId`. Helpers: `effectiveMrp`, `effectiveDiscountPercent`, `inStock`, `stockFor(size)`, `isLowStock`, `allImages`, `toGarment()`. Includes static list `demoProducts` (10 items).
* **`UserProfile`** ([user_profile.dart](file:///e:/SmartWear-main/lib/features/profile/models/user_profile.dart)): User account metadata (`name`, `phone`, `photoUrl`, `createdAt`).
* **`CartItem`** ([cart_item.dart](file:///e:/SmartWear-main/lib/features/cart/models/cart_item.dart)): Immutable cart entry (`id`, `productId`, `size`, `color`, `qty`). Generates deterministic document ID: `{productId}_{size}_{color}`.
* **`CartLine`** ([cart_line.dart](file:///e:/SmartWear-main/lib/features/cart/models/cart_line.dart)): Resolved cart presentation model joined with `Product`. Computes line total, out-of-stock, and missing variant flags.
* **`WishlistItem`** ([wishlist_item.dart](file:///e:/SmartWear-main/lib/features/wishlist/models/wishlist_item.dart)): Product favorited bookmark (`productId`, `addedAt`).
* **`Address`** ([address.dart](file:///e:/SmartWear-main/lib/features/addresses/models/address.dart)): Delivery address entity (`id`, `name`, `phone`, `line1`, `line2`, `city`, `state`, `pincode`, `isDefault`).
* **`OrderStatus`** ([order_status.dart](file:///e:/SmartWear-main/lib/features/orders/models/order_status.dart)): Enum (`placed`, `confirmed`, `shipped`, `delivered`, `cancelled`) with string keys, UI labels, and `fromKey` mapping.
* **`OrderItem`** ([order_item.dart](file:///e:/SmartWear-main/lib/features/orders/models/order_item.dart)): Immutable snapshot of purchased item (`productId`, `name`, `price`, `size`, `color`, `qty`, `imageUrl`).
* **`AppOrder`** ([app_order.dart](file:///e:/SmartWear-main/lib/features/orders/models/app_order.dart)): Order document entity (`id`, `uid`, `items`, `address`, `subtotal`, `shipping`, `total`, `paymentMethod`, `status`, `createdAt`, `updatedAt`).
* **`GarmentCategory`** ([garment_model.dart](file:///e:/SmartWear-main/lib/features/catalog/models/garment_model.dart#L1)): Enum (`tshirts`, `shirts`, `jeans`, `trousers`, `dresses`, `hoodies`, `jackets`, `cargoPants`).
* **`Garment`** ([garment_model.dart](file:///e:/SmartWear-main/lib/features/catalog/models/garment_model.dart#L25)): Presentation entity for virtual try-on staging.
* **`AuthSession`** ([auth_repository.dart](file:///e:/SmartWear-main/lib/features/auth/auth_repository.dart#L16)): Represents user auth state (`uid`, `email`, `isAdmin`).
* **`CompressedTryOnImage`** ([try_on_image_compressor.dart](file:///e:/SmartWear-main/lib/features/try_on/services/try_on_image_compressor.dart#L7)): Holds compressed `Uint8List bytes`, `width`, and `height`.
* **`CloudinaryUploadResult`** ([cloudinary_service.dart](file:///e:/SmartWear-main/lib/core/services/cloudinary_service.dart#L41)): Holds `secureUrl` and `publicId`.
* **`TryOnJobRecord`** ([try_on_service.dart](file:///e:/SmartWear-main/lib/features/try_on/services/try_on_service.dart#L32)): History record item (`id`, `status`, `createdAt`).
* **`TryOnJobState`** ([try_on_job_provider.dart](file:///e:/SmartWear-main/lib/features/try_on/providers/try_on_job_provider.dart#L16)): Manages job status, progress, error messages, and result bytes.
* **`TryOnFlowState`** ([try_on_flow_provider.dart](file:///e:/SmartWear-main/lib/features/try_on/providers/try_on_flow_provider.dart#L16)): Transient staging state (`garment`, `personImage`).

### 11.2 Business Rules to Preserve
1. **Model Category Mapping:**
   * Tops: `tshirts`, `shirts`, `hoodies`, `jackets`
   * Bottoms: `jeans`, `trousers`, `cargo-pants`
   * One-pieces: `dresses`
2. **Try-On Eligibility:** Products cannot be submitted for try-on unless `hasTryOnImage` is true (both `imageUrl` and `cloudinaryPublicId` are present). Local SVG fallback illustrations cannot be used as model inputs.
3. **Demo Data Identification:** Products marked `isDemoData: true` must display clear disclaimers that ratings and review counts are sample demonstration values.
4. **Currency Formatting:** Indian Rupee formatting via `formatInr(num value)` renders `₹` with 0 decimal places for whole numbers and 2 for decimals.
5. **Product Field Constraints:** Product names capped at 120 chars, descriptions at 2,000 chars, prices must be positive numbers, ratings bounded between 0 and 5.
6. **Admin Access Security:** Admin actions require Firebase Auth ID token custom claim `admin: true`. Hiding UI buttons is insufficient; Firestore security rules reject writes if the claim is missing.
7. **Stock Decrement on Confirmation:** Customers cannot mutate products directly. Stock decrement is executed atomically by an Admin transaction when advancing an order to `confirmed`.
8. **Image-Free Product Listings:** Products can be created and saved without images (`imageUrl: ''`, `images: []`). Customer and admin interfaces render deterministic initial-letter gradient placeholders (`ProductInitialPlaceholder`) without crashing or showing broken image icons.
9. **Demo Data Purge Safety:** Bulk deletion of demo products in the admin panel queries and deletes only documents where `isDemoData == true`, protected by a typed `"DELETE DEMO"` confirmation. Non-demo products are never touched by this purge.


---

## 12. UI-Redesign Safety Map

### 12.1 Layer Split
```text
┌────────────────────────────────────────────────────────────────────────┐
│ PURE UI LAYER (Safe to redesign, reskin, replace, restructure)          │
├────────────────────────────────────────────────────────────────────────┤
│ • lib/features/home/home_screen.dart                                   │
│ • lib/features/catalog/screens/catalog_screen.dart                     │
│ • lib/features/catalog/screens/garment_detail_screen.dart              │
│ • lib/features/try_on/try_on_screen.dart                               │
│ • lib/features/results/result_screen.dart                              │
│ • lib/features/auth/auth_screens.dart                                  │
│ • lib/features/admin/admin_screen.dart                                 │
│ • lib/features/admin/product_editor_screen.dart                        │
│ • lib/features/admin/admin_orders_screen.dart                          │
│ • lib/shared/widgets/* (all shared widgets)                           │
│ • lib/core/theme/app_theme.dart                                        │
└──────────────────────────────────┬─────────────────────────────────────┘
                                   │ Binds to & consumes
┌──────────────────────────────────▼─────────────────────────────────────┐
│ LOGIC & DATA LAYER (DO NOT MODIFY without contract updates)            │
├────────────────────────────────────────────────────────────────────────┤
│ • lib/core/config/* (cloudinary_config.dart, firebase_setup.dart)      │
│ • lib/core/services/* (cloudinary_service.dart)                        │
│ • lib/core/router.dart (preserve route paths and parameter formats)    │
│ • lib/features/auth/auth_repository.dart                               │
│ • lib/features/catalog/models/* (product.dart, garment_model.dart)     │
│ • lib/features/catalog/repositories/product_repository.dart            │
│ • lib/features/cart/models/*, repositories/*                           │
│ • lib/features/wishlist/models/*, repositories/*                       │
│ • lib/features/addresses/models/*, repositories/*                      │
│ • lib/features/orders/models/*, repositories/*                         │
│ • lib/features/profile/models/*, repositories/*                        │
│ • lib/features/admin/product_editor_controller.dart                    │
│ • lib/features/admin/product_form_validation.dart                      │
│ • lib/features/try_on/providers/*                                      │
│ • lib/features/try_on/services/*                                       │
│ • lib/shared/format_inr.dart                                           │
└────────────────────────────────────────────────────────────────────────┘
```

### 12.2 Screen Integration Contract
Every redesigned screen must bind to the following controllers, methods, and routes:

| Screen | Required Data Providers / Notifiers | Required Action Triggers & Callbacks | Required Navigation / Route Contracts |
| :--- | :--- | :--- | :--- |
| **Welcome** | `ref.watch(firebaseReadyProvider)` | None | `context.go('/sign-in')`, `context.go('/sign-up')` |
| **Auth** | `ref.watch(firebaseReadyProvider)` | `ref.read(authRepositoryProvider).signIn(...)`<br>`register(...)`<br>`sendPasswordReset(...)`<br>`refreshAdminClaim()` | `context.go('/welcome')`, `context.go('/admin')`, `context.go('/')`, `context.go('/forgot-password')` |
| **Profile** | `ref.watch(authSessionProvider)` | `ref.read(authRepositoryProvider).signOut()`<br>Invalidate user-scoped repositories & providers | `context.push('/results')`, `context.push('/catalog')`, `context.push('/admin')`, `context.go('/welcome')` |
| **Home** | `ref.watch(activeProductsProvider)` | None | `context.push('/catalog')`<br>`context.push('/catalog?category=<key>')`<br>`context.push('/garment/<id>', extra: product)`<br>`context.push('/try-on')` |
| **Catalog** | `ref.watch(activeProductsProvider)`<br>`ref.watch(firebaseReadyProvider)` | Local search & category filter | `context.push('/garment/<id>', extra: product)` |
| **Garment Detail** | `ref.watch(tryOnFlowProvider)` | `ref.read(tryOnFlowProvider.notifier).selectGarment(garment)` | `context.push('/try-on')` |
| **Try On** | `ref.watch(tryOnFlowProvider)`<br>`ref.watch(tryOnJobProvider)`<br>`ref.watch(firebaseReadyProvider)` | `ref.read(personImagePickerProvider)(source)`<br>`ref.read(tryOnFlowProvider.notifier).setPersonImage(xfile)`<br>`removePersonImage()`<br>`ref.read(tryOnJobProvider.notifier).submit(...)`<br>`reconnect()` | `context.push('/catalog')`, `context.push('/results')` |
| **Results** | `ref.watch(tryOnJobProvider)` | `ref.read(tryOnServiceProvider).listMyJobs()`<br>`ref.read(tryOnJobProvider.notifier).openJob(jobId)`<br>`reconnect()` | `context.go('/try-on')`, `context.go('/catalog')` |
| **Admin** | `ref.watch(adminAccessProvider)`<br>`ref.watch(adminProductsProvider)` | `ref.read(productRepositoryProvider).seedMissingDemoProducts()`<br>`setProductActive(product, bool)`<br>`deleteProduct(id)` | `context.push('/admin/product')`<br>`context.push('/admin/orders')` |
| **Product Editor** | `ref.watch(adminAccessProvider)`<br>`ref.watch(productEditorControllerProvider)` | `productEditorControllerProvider.notifier` methods | `context.pop(true)` |
| **Admin Orders** | `ref.watch(adminOrdersProvider)` | `ref.read(orderRepositoryProvider).updateStatus(id, status)` | `context.pop()` |

### 12.3 Completed Architectural Refactors
1. **Extracted `ProductEditorController`:** Cloudinary image uploading, state progress, multi-image list, variant chips, and Firestore persistence moved out of `ProductEditorScreen` into `ProductEditorController` (Notifier).
2. **Navigation Shell Refactored:** `StatefulShellRoute.indexedStack` wrapped in `AppShell` with live badge count from `cartCountProvider`.
3. **Data Layer Established:** Repositories and models created for Cart, Wishlist, Addresses, Profile, and Orders.

---

## 13. Quality, Risks and Open Questions

### 13.1 Code Quality & Latent Defects
* **Single Worker Bottleneck:** The laptop-hosted Python worker can only process one job at a time. Multiple concurrent users will experience queue delays.
* **Unsigned Upload Privacy Risk:** Because Cloudinary preset `smartwear_products` is unsigned, anyone inspecting the APK can extract the cloud name and preset to upload files. Stored try-on photos are publicly accessible via predictable URLs.
* **Fragile Deep Links:** Route `/garment/:id` expects `Product` in `state.extra`. If deep-linked without extra payload, it falls back to catalogue.

### 13.2 Open Decisions & Conventions
1. **Brand Identity:** The application is branded as **Smart Wear** ("Modern fashion & AI virtual try-on"), retaining internal package id `com.smartwear.virtual_try_on_ai`.
2. **Light Mode Only:** As decided, the application exclusively operates in clean Material 3 light theme.
3. **Stock Management:** Customers do not write to `products`. Inventory decrement occurs in an atomic Firestore transaction executed by the Admin when moving orders to `confirmed`.

---

## 14. How to Use This File

> [!IMPORTANT]
> **Directive for Future AI Agents and Developers:**  
> Before modifying, refactoring, or generating any frontend UI code in this repository:
> 1. **Read this document (`APP_ANALYSIS.md`) first** to understand the contractual boundaries, invariant Firestore fields, and Riverpod provider dependencies.
> 2. **Never modify files in the Logic & Data layer** without ensuring full backward compatibility with [firestore.rules](file:///e:/SmartWear-main/firebase/firestore.rules) and [tryon_job_contract.py](file:///e:/SmartWear-main/backend/tryon_worker/tryon_job_contract.py).
> 3. Verify all screen implementations against the [Integration Contract](#122-screen-integration-contract) to ensure data binding integrity.
