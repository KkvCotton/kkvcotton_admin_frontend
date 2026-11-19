# Testing Strategy – KKV Cotton Customer Application

## 1. Overview

The testing suite guarantees production-grade reliability across Flutter Web, Android, and iOS. Tests are partitioned into three core categories:
1. **Unit Tests**: Data models, serialization, form validation, business calculations (cart totals, discounts, taxes), and formatters.
2. **Widget & Component Tests**: UI components (product cards, banners, empty/error states, responsive layout switching).
3. **Integration & Flow Tests**: Navigation across GoRouter routes, Riverpod state transitions (adding to cart, checkout submission).

---

## 2. Running Test Suites

Execute test commands from `kkvcotton_admin_frontend/`:

```bash
# Run all automated tests
flutter test

# Run tests with code coverage analysis
flutter test --coverage

# View coverage in terminal or generate lcov HTML
genhtml coverage/lcov.info -o coverage/html
```

---

## 3. Test Structure

```text
test/
├── unit/
│   ├── core/
│   │   ├── formatters_test.dart       # Currency & date formatting
│   │   ├── validators_test.dart       # Email, phone, password validators
│   │   └── api_response_test.dart     # Envelope parsing
│   └── customer/
│       ├── cart_notifier_test.dart    # Cart calculation & quantity updates
│       └── wishlist_notifier_test.dart# Wishlist toggling
├── widgets/
│   ├── customer_product_card_test.dart# Product card rendering & badge display
│   ├── responsive_layout_test.dart    # Viewport breakpoint detection
│   └── empty_state_test.dart          # Empty cart/catalog fallbacks
└── widget_test.dart                   # Smoke test entrypoint
```

---

## 4. Key Testing Rules & Mocking Principles

1. **Zero Production Mock Data**: Production code communicates with the live backend. In test environments, Dio HTTP calls are intercepted via `MockAdapter` or Mockito to guarantee predictable offline unit testing.
2. **Responsive Screen Simulation**: Use `tester.view.physicalSize` and `tester.view.devicePixelRatio` to test mobile (<600px), tablet (600-1023px), and desktop (>=1024px) layouts accurately in widget tests.
3. **No Flaky Timers**: Ensure all animations, debouncers, or periodic banners are tested with `tester.pumpAndSettle()`.
