# KKV Cotton – Admin Web Frontend

A modern, responsive, production-ready textile e-commerce administration platform built with Flutter Web, Material 3, Riverpod, and GoRouter.

---

## 🧵 Brand & Design System

The application features a premium, minimalist textile-inspired aesthetic tailored for **KKV Cotton**:

- **Cotton White**: `#FAF9F6` (Scaffold & surfaces)
- **Warm Cream**: `#F3EFE7` (Card backgrounds & containers)
- **Natural Beige**: `#D8C8AE` (Borders, dividers & subtle accents)
- **Deep Charcoal**: `#292724` (Primary text & high-contrast elements)
- **Earth Brown**: `#77624C` (Brand primary, active states & accents)
- **Typography**: Strictly **Inter** (body, tables, inputs) and **Manrope** (headings, metric displays, brand title).

---

## 🏛️ Architecture & Tech Stack

This frontend is architected under clean **Feature-First** modular principles:

```
lib/
├── app/                  # Application widget, routes (GoRouter) & auth redirect guards
├── core/
│   ├── config/           # AppConfig with --dart-define support
│   ├── constants/        # Centralized REST API endpoints
│   ├── exceptions/       # Structured domain & network exceptions
│   ├── network/          # Dio client, AuthInterceptor (token rotation), ErrorInterceptor
│   ├── storage/          # Secure/persistent token & session storage
│   └── utils/            # Currency, Date, Debouncer & Form validators
├── theme/                # Centralized design system (Colors, Spacing, Typography, Theme)
├── common/
│   ├── components/       # AdminLayout, AdminSidebar, AdminHeader
│   └── widgets/          # AppButton, AppDataTable, AppMetricCard, AppDialog, etc.
└── features/
    ├── auth/             # Login, Forgot Password, Reset Password, Session lifecycle
    ├── dashboard/        # Real-time metrics, revenue, order stats & interactive charts
    ├── banners/          # Promotion banners CRUD, reordering, activation
    ├── categories/       # Category hierarchy, slug generation, SEO, image uploads
    ├── products/         # Catalog CRUD, multi-image upload, stock adjustment dialog
    ├── customers/        # Customer profiles, order histories, address inspectors
    ├── staff/            # Admin user management & role administration
    ├── orders/           # Order tracking, status transitions, timeline, cancellation
    ├── payments/         # Razorpay transaction ledger, backend refunds, verification
    ├── deliveries/       # Shipment tracking, partner assignments, delivery milestones
    └── settings/         # Store profile, shipping rates, tax & notification toggles
```

### Key Architectural Commitments:
1. **Zero Mock Data Policy**: Every single dashboard widget, data table, and analytics chart is powered exclusively by live Spring Boot REST APIs. When data or backends are unreachable, friendly error states with retry actions are rendered.
2. **Stateless JWT Auth & Token Rotation**: Interceptor automatically injects `Bearer <token>` on all outbound calls. Upon encountering a `401 Unauthorized`, it queues concurrent requests and seamlessly negotiates a token refresh via `POST /auth/refresh` before retrying pending requests.
3. **Razorpay Security Compliance**: The frontend **never** holds Razorpay API Key Secrets, webhook secrets, or executes signature verifications directly. All transactions, status queries, and refunds flow securely through authenticated backend proxy endpoints.
4. **Responsive Layouts**: Desktop (persistent sidebar & multi-column tables), Tablet (collapsible navigation & responsive forms), and Mobile (compact drawer & touch-friendly cards).

---

## 🚀 Getting Started

### Prerequisites
- **Flutter SDK**: `^3.47.0` (or stable 3.24+)
- **Dart SDK**: `^3.13.0`
- **Google Chrome** (for web development & testing)

### Installation
Clone the repository and install dependencies:
```bash
git clone https://github.com/KkvCotton/kkvcotton_admin_frontend.git
cd kkvcotton_admin_frontend
flutter pub get
```

### Environment Configuration
The backend base URL can be customized at runtime or build time using `--dart-define`:
```bash
# Default base URL is http://localhost:8080/api/v1
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080/api/v1
```

For staging or production deployments:
```bash
flutter build web --release --dart-define=API_BASE_URL=https://api.admin.kkvcotton.com/api/v1
```

---

## 🧪 Testing & Code Quality

### Static Analysis
Run the linter to verify zero analyzer warnings or errors:
```bash
flutter analyze
```

### Automated Unit & Widget Tests
Execute the unit and widget test suite:
```bash
flutter test
```
Tests cover:
- INR Currency and Date formatting utilities
- Form input validation rules (email, password complexity, numeric values)
- Generic Spring Boot API envelope deserialization (`ApiResponse<T>` and `PagedResponse<T>`)
- Reusable UI component smoke tests (`AppButton`, `AppStatusBadge`)

---

## 📦 Production Deployment

To compile an optimized, minified production release for web hosting (Nginx, Firebase Hosting, Cloudflare Pages, S3/CloudFront):

```bash
flutter build web --release
```

The output artifacts will be generated in `build/web/`.
Configure your web server to redirect all 404 paths to `index.html` to support `GoRouter` path-based routing.

---

## 🛡️ License
Private and proprietary. Copyright © 2026 KKV Cotton. All rights reserved.
