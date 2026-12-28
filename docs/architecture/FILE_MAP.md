# SmartWear Architecture & Code Navigation Map (FILE_MAP)

> **Last verified:** 2026-11-01  
> **Verified by:** Antigravity  
> **Path verification command:** `Get-Content docs/architecture/FILE_MAP.md | Select-String -Pattern '`([^`]+)`' -AllMatches | ForEach-Object { $_.Matches } | ForEach-Object { $_.Groups[1].Value } | Where-Object { $_ -match '^(lib|test|backend|tools|firebase|assets|docs|android)/|[a-zA-Z0-9_\-]+\.[a-z]+$' } | Sort-Object -Unique | ForEach-Object { [PSCustomObject]@{ Path = $_; Exists = Test-Path $_ } }`

---

## 2.1 Quick start (5 lines max)
1. **App entry point:** [lib/main.dart](file:///e:/SmartWear-main/lib/main.dart) initializes Flutter bindings, runs Firebase setup, and launches `ProviderScope`.
2. **Routing & guards:** [lib/core/router.dart](file:///e:/SmartWear-main/lib/core/router.dart) defines `GoRouter` declarative routes, shell destinations, and session redirect guards.
3. **Design system & theme:** [lib/core/theme/app_theme.dart](file:///e:/SmartWear-main/lib/core/theme/app_theme.dart) configures Material 3 light theme (tokens in [lib/core/theme/](file:///e:/SmartWear-main/lib/core/theme/)).
4. **Firebase initialization:** [lib/main.dart](file:///e:/SmartWear-main/lib/main.dart) binds platform options from [lib/firebase_options.dart](file:///e:/SmartWear-main/lib/firebase_options.dart) and sets `firebaseReadyProvider`.
5. **Navigation shell (bottom bar):** [lib/features/shell/app_shell.dart](file:///e:/SmartWear-main/lib/features/shell/app_shell.dart) hosts the 5-tab indexed bottom navigation and dynamic cart badge.

---

## 2.2 "I want to change X, edit Y" table

| Task | Edit these files | Do NOT edit |
|---|---|---|
| Change a colour or font | `lib/core/theme/app_colors.dart`, `lib/core/theme/app_text_styles.dart` | Feature screens with hardcoded hex codes; use design tokens only. |
| Change app name or tagline | `lib/core/config/app_brand.dart` | Package name `virtual_try_on_ai` in `pubspec.yaml` or Android `applicationId`. |
| Change shipping fee, free-shipping threshold, delivery days | `lib/core/config/shop_config.dart` | Summary logic in `lib/features/cart/logic/price_summary.dart`. |
| Add or change a route | `lib/core/router.dart` | `lib/app.dart` route wiring without checking session redirect guards. |
| Change the bottom tab bar | `lib/features/shell/app_shell.dart` | `lib/core/router.dart` tab branch indices out of sync with shell bar items. |
| Product card UI | `lib/shared/widgets/product_card.dart` | Legacy `lib/shared/widgets/garment_card.dart` (unused). |
| Product detail screen | `lib/features/catalog/screens/garment_detail_screen.dart`, `lib/features/catalog/screens/garment_detail_route.dart` | Data schema in `lib/features/catalog/models/product.dart`. |
| Product model fields | `lib/features/catalog/models/product.dart`, `firebase/firestore.rules` | Virtual try-on job schema in `firebase/firestore.rules`. |
| Product Firestore reads | `lib/features/catalog/repositories/product_repository.dart` | Direct Firestore instances in UI widgets; use Riverpod providers instead. |
| Cart logic | `lib/features/cart/repositories/cart_repository.dart`, `lib/features/cart/logic/price_summary.dart` | Cart item deterministic ID pattern `{productId}_{size}_{color}`. |
| Wishlist logic | `lib/features/wishlist/repositories/wishlist_repository.dart` | Document path `users/{uid}/wishlist/{productId}` in rules. |
| Address logic | `lib/features/addresses/repositories/address_repository.dart` | Firestore regex validations for phone and pincode in `firebase/firestore.rules`. |
| Order logic | `lib/features/orders/repositories/order_repository.dart` | Stock decrement transaction without matching inventory checks. |
| Checkout screen and place-order flow | `lib/features/checkout/checkout_screen.dart`, `lib/features/orders/repositories/order_repository.dart` | Order total invariant (`total == subtotal + shipping`) in `firebase/firestore.rules`. |
| Order status labels and timeline | `lib/features/orders/models/order_status.dart`, `lib/features/orders/orders_screens.dart` | Order status keys (`placed`, `confirmed`, `shipped`, `delivered`, `cancelled`). |
| Admin product editor | `lib/features/admin/product_editor_screen.dart`, `lib/features/admin/product_editor_controller.dart`, `lib/features/admin/product_form_validation.dart` | Preset configuration in `lib/core/config/cloudinary_config.dart`. |
| Admin orders list | `lib/features/admin/admin_orders_screen.dart` | Custom claim check `request.auth.token.admin == true` in rules. |
| Firestore security rules | `firebase/firestore.rules` | Former root location firestore.rules (relocated to `firebase/firestore.rules`). |
| Firestore indexes | `firebase/firestore.indexes.json` | Former root location firestore.indexes.json (relocated to `firebase/firestore.indexes.json`). |
| Cloudinary URL helper | `lib/core/utils/cloudinary_url.dart` | Hostname and transformation structure expected by Cloudinary CDN (res.cloudinary.com). |
| Demo products | `lib/features/admin/logic/demo_product_factory.dart`, `lib/features/admin/product_editor_screen.dart` | Products are created from the Create Product screen only. |
| Media or image catalogue | `lib/core/config/media_catalogue.dart` | License attribution records in `docs/legal/MEDIA_LICENSES.md`. |
| Try-on screens | `lib/features/try_on/try_on_screen.dart`, `lib/features/results/result_screen.dart` | Try-on state machine in `lib/features/try_on/providers/try_on_job_provider.dart`. |
| Try-on job logic (protected) | `lib/features/try_on/providers/try_on_job_provider.dart`, `lib/features/try_on/providers/try_on_flow_provider.dart`, `lib/features/try_on/services/try_on_service.dart`, `lib/features/try_on/services/person_image_validation.dart`, `lib/features/try_on/services/try_on_image_compressor.dart` | Do NOT edit without asking: protected contract with Python worker. |
| Python try-on worker | `backend/tryon_worker/tryon_worker.py`, `backend/tryon_worker/tryon_job_contract.py` | Cloudinary unsigned preset `smartwear_products` or worker lock leases. |
| Set an admin account | `tools/admin/set_admin_claim.py` | Client-side auth files (claims can only be minted via Firebase Admin SDK). |
| Motion, animation, reduce-motion setting | `lib/core/providers/reduce_motion_provider.dart`, `lib/core/theme/app_motion.dart`, `lib/shared/widgets/motion/pressable_scale.dart`, `lib/shared/widgets/motion/marquee.dart` | Hardcoded animation durations in presentation widgets. |
| Auth screens and sign-in logic | `lib/features/auth/auth_screens.dart`, `lib/features/auth/auth_repository.dart` | Token refresh and admin claim verification flow during routing redirects. |

---

## 2.3 Feature map

### auth
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/auth/auth_repository.dart` | repository / provider | Manages Firebase Auth sign-in, sign-up, sign-out, session stream, and ID token claim refresh. |
| `lib/features/auth/auth_screens.dart` | screen | Hosts WelcomeScreen, tabbed AuthScreen (sign-in, sign-up, forgot password), and ProfileScreen. |

### catalog
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/catalog/logic/product_filters.dart` | logic / provider | Defines ProductFilter, ProductSort, in-memory catalog filtering, and Riverpod providers. |
| `lib/features/catalog/models/garment_model.dart` | model | Defines Garment entity and category enums matching virtual try-on requirements. |
| `lib/features/catalog/models/product.dart` | model | Defines Firestore Product entity, deserialization, demo data flags, and default variants. |
| `lib/features/catalog/repositories/product_repository.dart` | repository / provider | Streams active/admin products from Firestore and handles CRUD operations. |
| `lib/features/catalog/screens/catalog_screen.dart` | screen | Displays browsable, searchable product grid with category pills, sorting sheet, and filters. |
| `lib/features/catalog/screens/garment_detail_route.dart` | widget / routing | Resolves product by ID from provider when missing from route extra, delegating to screen. |
| `lib/features/catalog/screens/garment_detail_screen.dart` | screen | Displays comprehensive garment specifications, photo carousel, size selector, and try-on trigger. |

### search
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/search/search_screen.dart` | screen | Provides debounced text search, recent search query chips, and real-time result cards. |

### cart
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/cart/cart_screen.dart` | screen | Displays shopping bag items, quantity adjustments, price summary card, and checkout navigation. |
| `lib/features/cart/logic/price_summary.dart` | logic | Computes bag subtotal, MRP savings, shipping fee calculation, and free shipping progress. |
| `lib/features/cart/models/cart_item.dart` | model | Represents stored Firestore cart subcollection document with deterministic composite ID. |
| `lib/features/cart/models/cart_line.dart` | model | Joins CartItem with corresponding Product entity to compute stock validity and line totals. |
| `lib/features/cart/repositories/cart_repository.dart` | repository / provider | Manages Firestore cart subcollection CRUD, quantity updates, and badge count stream. |

### wishlist
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/wishlist/models/wishlist_item.dart` | model | Represents customer favorite bookmark document stored under user wishlist subcollection. |
| `lib/features/wishlist/repositories/wishlist_repository.dart` | repository / provider | Manages user wishlist Firestore subcollection and streams real-time favorited IDs set. |
| `lib/features/wishlist/wishlist_screen.dart` | screen | Displays favorited items grid with direct add-to-bag and removal actions. |

### checkout
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/checkout/checkout_screen.dart` | screen | Single-screen checkout workflow for delivery address selection, payment method, and order submission. |

### orders
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/orders/models/app_order.dart` | model | Defines complete customer order data structure including item snapshots and delivery address. |
| `lib/features/orders/models/order_item.dart` | model | Immutable snapshot of a purchased product line at the moment of order placement. |
| `lib/features/orders/models/order_status.dart` | model / enum | Enumerates order lifecycle states (placed, confirmed, shipped, delivered, cancelled). |
| `lib/features/orders/orders_screens.dart` | screen | Displays customer order history list with status pill indicators, timeline, and cancellation action. |
| `lib/features/orders/repositories/order_repository.dart` | repository / provider | Manages Firestore orders collection, order placement, customer cancellation, and admin updates. |

### addresses
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/addresses/addresses_screen.dart` | screen | UI for managing saved customer shipping addresses, creating new addresses, and setting defaults. |
| `lib/features/addresses/models/address.dart` | model | Customer delivery address entity with phone and pincode regex validation helpers. |
| `lib/features/addresses/repositories/address_repository.dart` | repository / provider | Handles Firestore address CRUD and atomic batch updates ensuring a single default address. |

### profile
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/profile/models/user_profile.dart` | model | User profile document model storing display name, contact phone, avatar URL, and creation date. |
| `lib/features/profile/repositories/profile_repository.dart` | repository / provider | Manages user document in Firestore, creating default profile on first authentication. |

### admin
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/admin/admin_orders_screen.dart` | screen | Admin order management view allowing filtering by status and updating order progression. |
| `lib/features/admin/admin_screen.dart` | screen | Admin operations dashboard with metric cards, product management, search/filter, and bulk actions. |
| `lib/features/admin/logic/demo_product_factory.dart` | logic | Pure Dart factory for realistic image-free demo values with invented brands, price ranges, sizing, and demo tags. |
| `lib/features/admin/product_editor_controller.dart` | provider / controller | Riverpod Notifier managing multi-image Cloudinary uploads, form state, and transactional product saves. |
| `lib/features/admin/product_editor_screen.dart` | screen | Form interface for creating and editing products with image upload slots and variant chips. |
| `lib/features/admin/product_form_validation.dart` | logic | Pure validation helper verifying product form fields against Firestore security rule constraints. |


### try_on
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/try_on/providers/try_on_flow_provider.dart` | provider | Holds transient staged garment selection and selected user person photo prior to submission. |
| `lib/features/try_on/providers/try_on_job_provider.dart` | provider | State machine managing active virtual try-on job submission, upload progress, and completion. |
| `lib/features/try_on/services/person_image_validation.dart` | logic | Enforces valid file extensions (JPEG, PNG, WebP) and maximum 8 MB upload size for user photos. |
| `lib/features/try_on/services/try_on_image_compressor.dart` | logic | Decodes input image, normalizes EXIF orientation, and downscales longest side to 768px JPEG. |
| `lib/features/try_on/services/try_on_service.dart` | service / repository | Orchestrates person photo upload to Cloudinary, creates tryon_jobs Firestore doc, and polls status. |
| `lib/features/try_on/try_on_screen.dart` | screen | Two-step virtual try-on studio screen for staging clothing, picking person photo, and starting inference. |

### shell
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/shell/app_shell.dart` | screen / shell | Implements persistent 5-tab indexed navigation bar shell with live dynamic cart badge count. |

### dev
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/dev/dev_gallery_screen.dart` | screen | Debug-only visual design showcase rendering buttons, badges, editorial elements, and typography. |

### home
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/home/home_screen.dart` | screen | Storefront home screen featuring editorial hero banner, category carousel, and curated product sections. |

### results
| File | Layer | One-line purpose |
|---|---|---|
| `lib/features/results/result_screen.dart` | screen | Displays generated try-on imagery from Cloudinary, side-by-side comparison, and past job history drawer. |

### Core & Application Root (`lib/`, `lib/core/`)
| File | Layer | One-line purpose |
|---|---|---|
| `lib/app.dart` | widget / root | Root MaterialApp.router setup applying AppTheme and registering GoRouter navigation. |
| `lib/firebase_options.dart` | config / platform | Generated FlutterFire platform credentials and appId for Firebase initialization on Android. |
| `lib/main.dart` | entry point | Application entry point running Flutter binding, async Firebase bootstrap, and ProviderScope. |
| `lib/core/router.dart` | logic / routing | Defines GoRouter instance, indexed shell navigation, route hierarchy, and auth redirection rules. |
| `lib/core/config/app_brand.dart` | config | Centralized application brand identity constants (name and tagline). |
| `lib/core/config/cloudinary_config.dart` | config | Cloudinary cloud name, unsigned upload preset names, and maximum upload payload constraints. |
| `lib/core/config/firebase_setup.dart` | provider / config | Riverpod provider and custom exception signaling Firebase initialization readiness. |
| `lib/core/config/media_catalogue.dart` | config | Curated Unsplash CDN media assets for storefront hero banners and category card imagery. |
| `lib/core/config/shop_config.dart` | config | E-commerce business parameters including shipping charges, free shipping cutoff, and delivery spans. |
| `lib/core/providers/reduce_motion_provider.dart` | provider | Persistent user preference notifier enabling accessibility reduced motion across UI animations. |
| `lib/core/services/cloudinary_service.dart` | service | HTTP multipart upload client sending binary image payloads to Cloudinary unsigned upload preset. |
| `lib/core/services/firestore_error_mapper.dart` | logic | Translates raw Firestore and network exception codes into clean user-facing error messages. |
| `lib/core/services/product_seeder.dart` | service | Legacy 10-product catalog seeder (retained for backward compatibility; replaced by dummy seeder). |
| `lib/core/theme/app_colors.dart` | theme / tokens | Semantic color palette design tokens (brand, surfaces, borders, text, and accent tones). |
| `lib/core/theme/app_gradients.dart` | theme / tokens | Curated gradient definitions for hero backgrounds, cards, and decorative overlays. |
| `lib/core/theme/app_motion.dart` | theme / tokens | Centralized animation durations, physics easing curves, and marquee stagger constants. |
| `lib/core/theme/app_radius.dart` | theme / tokens | Corner radius tokens for cards, buttons, badges, sheets, and input fields. |
| `lib/core/theme/app_shadows.dart` | theme / tokens | Multi-layered elevation shadow tokens providing depth for floating UI surfaces. |
| `lib/core/theme/app_spacing.dart` | theme / tokens | Layout dimension constants (margins, paddings, gutters, and card spacing). |
| `lib/core/theme/app_text_styles.dart` | theme / tokens | Typography tokens defining font sizes, weights, line heights, and letter spacing. |
| `lib/core/theme/app_theme.dart` | theme | Material 3 light theme data binding color schemes, text styles, and component themes. |
| `lib/core/utils/cloudinary_url.dart` | logic | Injects format, quality, and width transforms into Cloudinary delivery URLs for optimized loading. |

### Shared Foundation & Widgets (`lib/shared/`)
| File | Layer | One-line purpose |
|---|---|---|
| `lib/shared/format_inr.dart` | logic / helper | Utility function formatting numeric currency values into Indian Rupee strings with symbol (`₹`). |
| `lib/shared/widgets/app_badge.dart` | widget | Compact badge indicator for discounts, categories, stock counts, and status labels. |
| `lib/shared/widgets/app_empty_state.dart` | widget | Reusable empty state view with illustration, title, description, and action button. |
| `lib/shared/widgets/app_error_state.dart` | widget | Standardized error container with descriptive message and retry callback trigger. |
| `lib/shared/widgets/app_network_image.dart` | widget | Cached network image loader with shimmer placeholder and graceful fallback on load error. |
| `lib/shared/widgets/brand_mark.dart` | widget | App bar brand header icon lockup delegating to SmartWearLogo. |
| `lib/shared/widgets/catalogue_image.dart` | widget | Polymorphic image renderer handling network images, local SVGs, and category fallbacks. |
| `lib/shared/widgets/category_chip.dart` | widget | Category selector chip component (legacy component; verified 0 external imports). |
| `lib/shared/widgets/category_tile.dart` | widget | Visual category card with background imagery and label (used in dev gallery). |
| `lib/shared/widgets/garment_card.dart` | widget | Legacy apparel product card with Hero image (verified 0 external imports). |
| `lib/shared/widgets/price_text.dart` | widget | Composite typography widget showing price, strikethrough MRP, and discount percentage badge. |
| `lib/shared/widgets/primary_button.dart` | widget | Standardized interactive button with loading spinner, icon support, and styling variants. |
| `lib/shared/widgets/product_card.dart` | widget | Presentation component for fashion items with image, price, discount badge, and favorite toggle. |
| `lib/shared/widgets/product_card_skeleton.dart` | widget | Animated shimmer skeleton loading placeholder matching product card proportions. |
| `lib/shared/widgets/product_card_view.dart` | widget | Riverpod wrapper connecting ProductCard presentation with wishlist repository state. |
| `lib/shared/widgets/product_initial_placeholder.dart` | widget | Renders initial letter placeholder over curated editorial gradients with subtle watermark for image-free garments. |
| `lib/shared/widgets/product_list_tile.dart` | widget | Horizontal layout product row for cart items, search listings, and order line displays. |
| `lib/shared/widgets/quantity_stepper.dart` | widget | Compact plus/minus stepper widget for modifying item quantities within the cart. |
| `lib/shared/widgets/section_header.dart` | widget | Section header row displaying section title, subtitle, and optional trailing text action. |
| `lib/shared/widgets/section_heading.dart` | widget | Backward-compatible alias widget wrapping and forwarding parameters to SectionHeader. |
| `lib/shared/widgets/smartwear_logo.dart` | widget | Scalable vector logo and typography wordmark supporting full and compact icon-only modes. |
| `lib/shared/widgets/editorial/eyebrow_label.dart` | widget | Small uppercase letter-spaced editorial category tag for section headers. |
| `lib/shared/widgets/editorial/glow_headline.dart` | widget | Bold headline text rendered with subtle gradient illumination effect. |
| `lib/shared/widgets/editorial/glow_orb.dart` | widget | Radial gradient decorative light sphere providing subtle background glow for hero sections. |
| `lib/shared/widgets/editorial/hairline_grid.dart` | widget | Custom painted fine background grid pattern adding architectural depth to hero containers. |
| `lib/shared/widgets/editorial/stage_background.dart` | widget | Background container combining hairline grid lines and radial glow orbs for hero showcases. |
| `lib/shared/widgets/motion/marquee.dart` | widget | Smooth horizontally scrolling announcement banner ticker for promotional alerts. |
| `lib/shared/widgets/motion/pressable_scale.dart` | widget | Micro-interaction wrapper scaling widget down on tap, respecting reduce-motion setting. |

---

## 2.4 Data map (Firestore and storage)

| Firestore path | Written by (file) | Read by (file) | Rules block (file and line) | Model class (file) |
|---|---|---|---|---|
| `products/{productId}` | `lib/features/catalog/repositories/product_repository.dart` | `lib/features/catalog/repositories/product_repository.dart`, `lib/features/cart/repositories/cart_repository.dart`, `lib/features/orders/repositories/order_repository.dart` | `firebase/firestore.rules:254-265` | `Product` in `lib/features/catalog/models/product.dart` |
| `users/{uid}` | `lib/features/profile/repositories/profile_repository.dart` | `lib/features/profile/repositories/profile_repository.dart` | `firebase/firestore.rules:267-283` | `UserProfile` in `lib/features/profile/models/user_profile.dart` |
| `users/{uid}/cart/{itemId}` | `lib/features/cart/repositories/cart_repository.dart` | `lib/features/cart/repositories/cart_repository.dart` | `firebase/firestore.rules:285-302` | `CartItem` in `lib/features/cart/models/cart_item.dart` |
| `users/{uid}/wishlist/{productId}` | `lib/features/wishlist/repositories/wishlist_repository.dart` | `lib/features/wishlist/repositories/wishlist_repository.dart` | `firebase/firestore.rules:304-312` | `WishlistItem` in `lib/features/wishlist/models/wishlist_item.dart` |
| `users/{uid}/addresses/{id}` | `lib/features/addresses/repositories/address_repository.dart` | `lib/features/addresses/repositories/address_repository.dart` | `firebase/firestore.rules:314-348` | `Address` in `lib/features/addresses/models/address.dart` |
| `orders/{orderId}` | `lib/features/orders/repositories/order_repository.dart` | `lib/features/orders/repositories/order_repository.dart` | `firebase/firestore.rules:350-394` | `AppOrder` in `lib/features/orders/models/app_order.dart` |
| `tryon_jobs/{jobId}` | Flutter: `lib/features/try_on/services/try_on_service.dart`<br>Worker: `backend/tryon_worker/tryon_worker.py` | Flutter: `lib/features/try_on/services/try_on_service.dart`<br>Worker: `backend/tryon_worker/tryon_worker.py` | `firebase/firestore.rules:396-459` | `TryOnJobRecord` in `lib/features/try_on/services/try_on_service.dart` |
| `tryon_worker_locks/{lockId}` | Worker: `backend/tryon_worker/tryon_worker.py` | Worker: `backend/tryon_worker/tryon_worker.py` (Client access explicitly denied) | `firebase/firestore.rules:461-464` | `dict` in `backend/tryon_worker/tryon_worker.py` |

> [!NOTE]
> **Firebase Storage:** `firebase/storage.rules` exists in the repository, but Firebase Storage is **UNUSED** by the current application. Try-on inputs, try-on results, and product images are stored directly on Cloudinary via the unsigned preset `smartwear_products`. Verified via codebase scan: zero references to `firebase_storage` exist in `lib/`.

---

## 2.5 Protected files (do not change without asking)

The following files are strictly protected. Modifications risk breaking runtime functionality, server synchronization, or security access:

1. `lib/features/try_on/providers/` and `lib/features/try_on/services/`: Contains delicate virtual try-on flow orchestration, image downscaling, and status polling logic synchronized with the external worker.
2. `lib/firebase_options.dart`: Automatically generated by the FlutterFire CLI; manual edits will be overwritten or cause project configuration mismatches.
3. `firebase/firestore.rules`: Security barrier enforcing authorization, schema shapes, and admin claims; edits require validation and explicit deployment via Firebase CLI.
4. `android/app/google-services.json`: FlutterFire Android client configuration file; moving or modifying it breaks Android Firebase initialization.
5. `pubspec.yaml` package name (`virtual_try_on_ai`) and Android `applicationId` (`com.smartwear.virtual_try_on_ai`): Identifiers tied to Firebase app registration; changing them prevents Firebase and Cloudinary connections.
6. Anything in `android/` and `ios/`: Platform wrapper configurations that should remain untouched unless required for native SDK integrations.
7. See [APP_ANALYSIS.md §12.1](file:///e:/SmartWear-main/docs/architecture/APP_ANALYSIS.md#12-ui-redesign-safety-map) for the authoritative UI-redesign layer split and logic protection boundaries.

---

## 2.6 Where the rules and deploy commands are

- **Firestore rules file:** `firebase/firestore.rules`
- **Firestore indexes file:** `firebase/firestore.indexes.json`
- **Firebase CLI configuration:** `firebase.json` (maps rules to `firebase/firestore.rules` and indexes to `firebase/firestore.indexes.json`)
- **Deploy command:** Run from the repository root:
  ```powershell
  firebase deploy --only firestore:rules
  ```
  *(Add `--dry-run` to test compilation before publishing)*
- **Admin setup guide:** [docs/setup/SETUP_FIREBASE.md](file:///e:/SmartWear-main/docs/setup/SETUP_FIREBASE.md)

---

## 2.7 Backend, tools, assets, tests, docs

### `backend/tryon_worker/`
- `backend/tryon_worker/tryon_worker.py`: Single-worker daemon listening for pending Firestore try-on jobs, downloading Cloudinary assets, executing FASHN VTON 1.5 model inference, uploading results, and updating Firestore job status.
- `backend/tryon_worker/tryon_job_contract.py`: Shared validation functions enforcing strict HTTPS Cloudinary URLs, public ID segments, and model input parameter constraints.
- `backend/tryon_worker/test_tryon_job_contract.py`: Pytest suite validating try-on contract rules and parameter edge cases.
- `backend/tryon_worker/README.md`: Execution instructions for running the worker in an external FASHN conda environment.
- *External Dependency:* FASHN VTON (`from fashn_vton import TryOnPipeline`) is **not vendored** in this repository; the worker runs externally with model weights located on the host machine.

### `tools/`
- `tools/admin/set_admin_claim.py`: Python CLI tool using `firebase-admin` to grant or revoke the `admin: true` custom claim on existing Firebase Auth accounts.

### `assets/`
- `assets/brand/`: Core brand vector assets (`assets/brand/smartwear_mark.svg`).
- `assets/garments/`: Local SVG fashion illustration fallbacks categorized by garment type (`dresses/`, `shirts/`, `trousers/`, `tshirts/`).

### `test/` (Flutter test suite)
- `integration_test/step1_admin_flow_test.dart`: On-device Step 1 admin flow covering demo creation, filtering, typed deletion, and customer shell smoke check.
- `integration_test/batch1_flow_test.dart`: Batch 1 customer sign-in, catalog, address, and cash-on-delivery order flow.
- `test/admin_step1_test.dart`: Unit and widget tests for the demo product factory, duplicate logic, image-free validation, admin list filters, demo-only deletion, and placeholder widget rendering.
- `test/admin/product_rules_contract_test.dart`: Verifies the editor product map against the Firestore `validProduct()` contract.
- `test/admin/dump_product_payload_test.dart`: Dumps the real create payload for local Firestore rules evaluation.
- `tools/rules_test/product_create.test.js`: Runs the dumped payload against the exact Firestore rules in the emulator.
- `test/cart_screen_test.dart`: Verifies CartScreen empty states, item lists, and price summary calculations.
- `test/cloudinary_service_test.dart`: Validates multipart HTTP image upload logic and preset parameters.
- `test/cloudinary_url_test.dart`: Tests Cloudinary URL transform formatting and fallback handling.
- `test/models_and_validation_test.dart`: Tests entity serialization and regex validation for addresses, orders, and cart items.
- `test/person_image_validation_test.dart`: Validates user try-on image size boundaries and mime types.
- `test/product_card_layout_test.dart`: Widget test checking responsive badge positioning and layout of ProductCard.
- `test/product_editor_screen_test.dart`: Tests admin product editor form validation and state transitions.
- `test/product_form_validation_test.dart`: Tests pure product validation logic against Firestore schema rules.
- `test/product_test.dart`: Validates Firestore Product model JSON parsing and default fallback values.
- `test/repositories_test.dart`: Tests CRUD and stream behavior across Cart, Address, Order, and Wishlist repositories.
- `test/try_on_image_compressor_test.dart`: Tests EXIF orientation normalization, aspect downscaling, and compression.
- `test/widget_test.dart`: Smoke test ensuring app launches and boots up through VirtualTryOnApp.

### `docs/`
- Master document index: [docs/INDEX.md](file:///e:/SmartWear-main/docs/INDEX.md) (refer to this index for full details).
- `docs/architecture/APP_ANALYSIS.md`: Comprehensive system analysis, UI specs, Firestore schemas, state management, and safety contracts.
- `docs/plans/SHOP_ROADMAP.md`: Multi-step roadmap to elevate SmartWear shopping experience to Myntra-style standard (Steps 1-7).
- `docs/research/myntra/step1/FINDINGS_STEP1.md`: UI/UX research study recording Myntra home, listing, PDP, and bag screen patterns for Step 1.
- `docs/research/myntra/step1/`: Step 1 observational screenshots from Myntra app research.
- `docs/verification/step1/`: Step 1 visual verification screenshots of the upgraded SmartWear app.
- `docs/setup/SETUP_FIREBASE.md`: Step-by-step setup guide for Firebase Auth, Firestore, rules, and Cloudinary.
- `docs/assets/ASSETS_LICENSES.md`: Attribution and license records for local vector brand assets.
- `docs/legal/MEDIA_LICENSES.md`: Unsplash photo credits and licensing terms for catalogue products.
- `docs/research/myntra/FINDINGS.md`: Competitor UX analysis of the Myntra Android application.
- `docs/research/myntra/`: 12 reference UI screenshots from Myntra app research.
- `docs/verification/`: 12 visual verification screenshots of the SmartWear app.
- `README.md`: Root project overview covering architecture, setup, and build commands.
- `REORG_REPORT.md`: Audit report documenting the phase 1 repository reorganisation.

---

## 2.8 Known problems and duplicates (do not fix, only report)

1. **Resolved `valueOrNull` compile errors in `lib/features/cart/cart_screen.dart`:**
   - Lines 26 and 44: Replaced non-existent `valueOrNull` getter with Riverpod's standard `.value` getter on `AsyncValue`, resolving the debug build failure and bringing `flutter analyze` to 0 issues.
2. **Duplicate and near-duplicate files:**
   - `lib/shared/widgets/section_heading.dart` (legacy wrapper) vs `lib/shared/widgets/section_header.dart` (full implementation).
   - `lib/shared/widgets/brand_mark.dart` (wrapper) vs `lib/shared/widgets/smartwear_logo.dart` (full implementation).
   - `lib/features/orders/orders_screens.dart` (plural file name containing a single `OrdersScreen` class).
3. **Files verified as unused (0 external imports across `lib/` and `test/`):**
   - `lib/shared/widgets/garment_card.dart`: Defined but never imported elsewhere.
   - `lib/shared/widgets/category_chip.dart`: Defined but never imported elsewhere.
   - `lib/core/services/product_seeder.dart`: Defined but never called (repository calls `DummyProductSeeder`).
   - `firebase/storage.rules`: Security rules for Firebase Storage present, but Firebase Storage is completely unused by the app.
4. **Documents referenced in docs but absent on disk:**
   - `ECOMMERCE_PLAN.md`: Referenced in `docs/INDEX.md` line 55 (pending user creation).
   - `PROMPT_*.md`: Referenced in `docs/INDEX.md` line 56 (pending user creation).

---

## 2.9 Metadata
- **Last verified:** 2026-11-01
- **Verified by:** Antigravity
- **Path verification command:**
  ```powershell
  Get-Content docs/architecture/FILE_MAP.md | Select-String -Pattern '`([^`]+)`' -AllMatches | ForEach-Object { $_.Matches } | ForEach-Object { $_.Groups[1].Value } | Where-Object { $_ -match '^(lib|test|backend|tools|firebase|assets|docs|android)/|[a-zA-Z0-9_\-]+\.[a-z]+$' } | Sort-Object -Unique | ForEach-Object { [PSCustomObject]@{ Path = $_; Exists = Test-Path $_ } }
  ```
