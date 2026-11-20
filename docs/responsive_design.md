# Responsive Design Specification – KKV Cotton Customer App

## 1. Responsive Philosophy

The KKV Cotton Customer Application employs a **mobile-first, adaptive responsive design architecture**. Rather than simply resizing desktop elements, each screen is architected to deliver an ergonomic, native-feeling experience across smartphones, tablets, laptops, and ultra-wide desktop monitors.

---

## 2. Breakpoint Grid

The application defines centralized, standardized breakpoints in `lib/core/utils/responsive_layout.dart`:

| Device Tier | Viewport Width | Typical Devices | Navigation Pattern | Catalog Grid Columns |
|---|---|---|---|---|
| **Small Mobile** | `< 360 px` | Galaxy Fold (folded), iPhone SE (1st gen) | Bottom Bar + Compact AppBar | 1 Column |
| **Mobile** | `360 px – 599 px` | iPhone 14/15, Pixel 7/8, Galaxy S23 | Bottom Bar + Standard AppBar | 2 Columns |
| **Tablet** | `600 px – 1023 px` | iPad mini, iPad 10th, Galaxy Tab S8 | Adaptive Rail / Drawer + Header | 3 Columns |
| **Desktop** | `1024 px – 1439 px` | MacBooks, 1080p Laptops | Top Sticky Nav + Mega Menu | 4 Columns |
| **Large Desktop**| `≥ 1440 px` | 2K/4K Monitors, iMac | Centered 1400px Max-Width Canvas | 4 – 5 Columns |

---

## 3. Platform Navigation Patterns

### 3.1 Mobile & Small Tablet Viewport (`< 1024 px`)
- **Primary Navigation**: Fixed `BottomNavigationBar` with 5 persistent tabs:
  1. `Home` (Textile discovery, hero banners, curated collections)
  2. `Categories` (Taxonomy tree, saree & dhoti collections)
  3. `Search` (Instant search with filters)
  4. `Wishlist` (Saved favorites with dynamic count badge)
  5. `Account` (Profile, Orders, Addresses, Support)
- **Top Bar**: Minimalist header displaying the KKV Cotton logo, category quick-scroll pill bar, and a prominent **Cart Icon** with live badge count.
- **Drawer**: Supplementary slide-out navigation for customer support, shipping policies, and wholesale inquiries.

### 3.2 Desktop & Wide Viewport (`≥ 1024 px`)
- **Header**: Sticky top navigation bar containing:
  - Brand identity logo.
  - Full-width category menu bar (`Pure Silk & Cotton Sarees`, `Traditional Dhotis`, `Men's Cotton Wear`, `Organic Handloom`).
  - Centered live search input with keyboard shortcut support (`/` or `Ctrl+K`).
  - Action tray: Wishlist counter button, Cart dropdown/drawer trigger, Account dropdown menu.
- **Footer**: Rich four-column footer with quick links, fabric care instructions, newsletter signup, and copyright notices.
- **Content Boundaries**: The primary body is constrained within `maxWidth: 1320px` and horizontally centered with `EdgeInsets.symmetric(horizontal: 24.0)`.

---

## 4. Product Catalog & Details Responsiveness

### 4.1 Product Cards
- Cards maintain fixed vertical aspect ratio (`0.68` - `0.72`) to prevent layout shifts.
- Product images use `BoxFit.cover` with rounded top corners (`BorderRadius.circular(12)`).
- Fabric tag badge ("100% Pure Cotton", "Handloom") overlayed on top-left of image.
- Quick add-to-cart button adapts to full-width button on mobile and floating overlay button on desktop.

### 4.2 Product Detail Screen (`/products/:slug`)
- **Mobile**:
  - Vertical stack layout.
  - Top full-width image carousel with pagination dots.
  - Price, discounts, fabric specifications, size selector, and action buttons stacked cleanly.
  - Sticky bottom action bar ("Add to Cart" and "Buy Now") for instant thumbs-reach purchasing.
- **Desktop**:
  - Two-column split layout (`55%` gallery, `45%` purchase configuration).
  - Left column: High-resolution image viewport with vertical thumbnail strip and hover zoom.
  - Right column: Sticky scrollable details container with title, SKU, price breakdown, weave/cotton certification, quantity stepper, and delivery pincode checker.

---

## 5. Touch & Accessibility Targets

- Minimum touch target for all interactive buttons, links, and icons: **48 × 48 px**.
- Adequate padding between adjacent interactive elements (min 8 px).
- Text contrast ratios exceed WCAG AAA standards for all primary typography on cotton cream backgrounds.
- High-contrast visual focus indicators for keyboard navigation on Web.
