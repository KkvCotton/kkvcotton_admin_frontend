# KKV Cotton Customer Application Architecture

## 1. Overview & High-Level Architecture

The KKV Cotton Customer Application is a multi-platform e-commerce solution built with **Flutter & Dart**, engineered for seamless execution across **Flutter Web, Android, and iOS**. It adheres to **Clean Architecture** and **Feature-First** principles, operating within the shared mono-repository while maintaining strict separation from the admin back-office application.

```
                           +----------------------------------------+
                           |          Presentation Layer            |
                           |  (Screens, Widgets, Controllers)       |
                           +-------------------+--------------------+
                                               |
                                               v
                           +----------------------------------------+
                           |           Application Layer            |
                           |   (Riverpod State Notifiers/Providers) |
                           +-------------------+--------------------+
                                               |
                                               v
                           +----------------------------------------+
                           |             Domain Layer               |
                           |     (Entities, Value Objects, Use Cases)|
                           +-------------------+--------------------+
                                               |
                                               v
                           +----------------------------------------+
                           |             Data Layer                 |
                           |  (Repositories, DTOs, Local/Remote DS) |
                           +----------------------------------------+
```

## 2. Directory Layout & Application Boundaries

All code inside `kkvcotton_admin_frontend` is strictly partitioned:

```text
lib/
├── main.dart                      # Unified application entry point
├── core/                          # Cross-cutting foundational infrastructure
│   ├── config/                    # Global environment configurations
│   ├── constants/                 # Endpoints, shared constants, asset paths
│   ├── network/                   # Dio client, interceptors, error parsers
│   ├── storage/                   # SharedPreferences, secure session storage
│   ├── security/                  # Encryption & token storage policies
│   ├── utils/                     # Formatting, debouncing, breakpoint helpers
│   └── validators/                # Form validation logic
│
├── theme/                         # Centralized Cotton & Textile design system
│   ├── app_theme.dart             # Material 3 light/dark theme configurations
│   ├── app_colors.dart            # Pure cotton, warm cream, beige, charcoal
│   ├── app_typography.dart        # Strict Inter and Manrope typography
│   └── app_dimensions.dart        # Breakpoints, border radiuses, spacings
│
├── shared/                        # Shared UI primitives, models & utilities
│   ├── widgets/                   # AppButton, AppTextField, EmptyState, etc.
│   ├── models/                    # PagedResponse, ApiResponse, Status types
│   ├── services/                  # Analytics, logging, connectivity listeners
│   └── extensions/                # Context extensions, string/number helpers
│
├── customer/                      # PURE CUSTOMER APPLICATION
│   ├── app/
│   │   ├── customer_app.dart      # Customer application widget wrapper
│   │   └── customer_router.dart   # Customer GoRouter route definitions
│   ├── core/
│   │   ├── layout/                # CustomerScaffold, ResponsiveHeader, Footer
│   │   ├── navigation/            # BottomNavigationBar, AdaptiveNavigation
│   │   └── widgets/               # Cotton trust badges, promo banners
│   ├── features/                  # Customer feature slices (presentation/data)
│   │   ├── home/                  # Hero carousel, category highlights, grids
│   │   ├── authentication/        # Login, registration, forgot password
│   │   ├── onboarding/            # Welcome intro, textile story splash
│   │   ├── banners/               # Promotional & seasonal campaign banners
│   │   ├── categories/            # Category catalog, tree navigation
│   │   ├── products/              # Product listing, filtering, product detail
│   │   ├── search/                # Search bar, recent searches, live query
│   │   ├── cart/                  # Cart state, item counts, price summary
│   │   ├── wishlist/              # Wishlist management & cart migration
│   │   ├── checkout/              # Address selection, order review
│   │   ├── payments/              # Razorpay checkout integration
│   │   ├── orders/                # Customer order tracking & history
│   │   ├── profile/               # Customer account profile & info
│   │   ├── addresses/             # Saved shipping & billing addresses
│   │   ├── notifications/         # Customer notifications inbox
│   │   ├── support/               # Help center, FAQs, customer support
│   │   └── settings/              # Language, notifications, appearance
│   └── shared/
│       ├── widgets/               # CustomerProductCard, PriceDisplay, etc.
│       └── models/                # Customer-specific shared models
│
└── admin/                         # PURE ADMIN APPLICATION
    ├── features/                  # Relocated admin modules
    └── ...                        # Admin dashboards, catalog & order management
```

## 3. Strict Layer Boundaries

1. **Presentation Layer**:
   - Contains UI widgets and screens built with Flutter.
   - Listens to Riverpod state (`ref.watch()`) and dispatches user actions (`ref.read().notifier`).
   - Adapts dynamically to screen size via `ResponsiveLayout` and `AppBreakpoints`.
   - Never calls `Dio` or storage directly.

2. **Application (State) Layer**:
   - Implemented with **Flutter Riverpod** (`StateNotifierProvider`, `AsyncNotifierProvider`, `FutureProvider`).
   - Manages state transformations for Cart, Wishlist, Authentication, Search, and Catalog filters.
   - Decoupled from the UI framework; emits pure immutable state models.

3. **Domain Layer**:
   - Encapsulates pure business entities (e.g., `Product`, `Category`, `CartItem`, `CustomerOrder`, `Address`).
   - Contains business validation rules (e.g., minimum cart quantity, coupon calculation).

4. **Data Layer**:
   - **Repositories**: Implement domain interface definitions and abstract data sources.
   - **Remote Data Sources**: Use the shared `ApiClient` (Dio) to interact with Spring Boot REST endpoints.
   - **Local Data Sources**: Persist guest cart, wishlist, and session tokens via `SharedPreferences`.

## 4. State Management with Riverpod

- **Customer Auth**: `customerAuthProvider` tracks `CustomerAuthState` (Guest, Authenticated, Loading).
- **Cart**: `cartProvider` persists guest items locally; when customer logs in, local items synchronize.
- **Wishlist**: `wishlistProvider` persists user favorites with reactive heart badges.
- **Catalog & Search**: `productFilterProvider` and `searchQueryProvider` trigger debounced queries to the backend.

## 5. Security & Isolation

- **Token Isolation**:
  - Admin tokens are stored under `admin_auth_token`.
  - Customer tokens are stored under `customer_auth_token`.
- **Route Separation**:
  - Customer routes operate at root (`/`, `/products`, `/cart`, etc.).
  - Admin routes are protected and strictly under `/admin/...`.
  - Logging out of the customer app has zero impact on any open admin session.
