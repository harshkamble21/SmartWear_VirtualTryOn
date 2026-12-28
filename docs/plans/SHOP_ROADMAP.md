# SmartWear Fashion E-Commerce Roadmap

A multi-step roadmap to elevate SmartWear's shopping experience up to a Myntra-style standard with rich aesthetics, real-time Firestore catalog management, and virtual try-on.

---

## Step 1: Admin Panel Upgrade & Myntra Research
**Status:** [ ] In Progress (phone integration proof and complete manual flow remain open)

- [x] Conduct read-only UI/UX study of the official Myntra app on connected Android phone (`docs/research/myntra/step1/FINDINGS_STEP1.md`).
- [x] Upgrade Admin Dashboard (`/admin`) with real-time operations summary metrics (Total Products, Active, Out of Stock, Low Stock (1-2 units), Orders Today, Orders Awaiting Confirmation, Total Orders).
- [x] Implement Admin shortcuts (Products list, Add product, Orders).
- [x] Upgrade Admin Products list with search (name, brand, SKU, tags), multi-filters (category, stock, status, demo vs real), thumbnail fallback to initial letter over editorial gradient, active and featured toggles, quick actions (edit, duplicate, deactivate, delete), and multi-select bulk operations (activate, deactivate, demo delete with "DELETE DEMO" confirmation).
- [x] Upgrade Product Editor (`/admin/product`): reorganize into Basics, Sizes & Stock (with total stock count), Details, and Try-On. Support image-free products with clear "Add images later" guidance and initial gradient placeholders. Add one-tap Duplicate action creating `<name> (copy)` set as inactive.
- [x] Integrate image-free demo product filling directly inside Create Product screen ("Fill with dummy data" action and "Mark as demo product" switch).
- [x] Upgrade Admin Orders (`/admin/orders`) with status tabs (`Placed`, `Confirmed`, `Shipped`, `Delivered`, `Cancelled`, `All`), item details, customer address snapshot, price breakdown, and allowed status flow with stock decrement confirmation and customer-only cancel notice.
- [x] Document Firestore rules invariant for demo-only deletions and verify rules validation.
- [x] Automated unit and widget test coverage (`test/admin_step1_test.dart`).
- [ ] Phone integration and live admin-flow verification: the integration test is created, but all three allowed phone attempts stopped before completing the flow.

---

## Step 2: Home Page Redesign
**Status:** [ ] Planned

- Top editorial bar with brand styling, search access, wishlist, and bag badges.
- Category quick-navigation row with high-engagement circular or rounded cards.
- Hero promotional banner carousel with smooth page indicators and sale badges.
- Curated deal sections: "Steal of the Day", "Trending Now", "New Arrivals", "SmartWear Originals".
- Floating/sticky virtual try-on highlight banner.
- Bottom navigation with active badges and animated tab transitions.

---

## Step 3: Listing & Category Catalog
**Status:** [ ] Planned

- 2-column editorial grid density matching Myntra standards.
- Sticky filter and sort action bar with bottom sheet modal controls.
- Active filter chips row with one-tap removal.
- Product card enhancements: image carousel/initial fallback, brand line, product title, price, MRP with strikethrough, discount percentage badge, star rating chip, wishlist heart toggle, and one-tap quick-add / try-on entry.
- Infinite scroll pagination / efficient batch loading with skeleton shimmer placeholders.

---

## Step 4: Product Detail Page (PDP) Experience
**Status:** [ ] Planned

- Multi-image zoomable photo gallery with pagination pill and full-screen preview.
- Brand name and garment title hierarchy with reviews & rating summary chip.
- Pricing block: Selling price, MRP strikethrough, effective discount badge, and "inclusive of all taxes" label.
- Available offers and coupon promotional cards.
- Interactive size selector with sold-out strikethrough styling and low stock counter ("Only N left").
- Color selection swatches.
- Pincode delivery estimator with realistic delivery day calculation.
- Product highlights, material & fabric care, and specifications accordion tables.
- Return and exchange policy banner.
- Verified customer reviews list with rating distribution bars.
- "You May Also Like" recommendation carousel.
- Sticky bottom action bar with Wishlist button and primary "Add to Bag" CTA.

---

## Step 5: Bag & Checkout Flow
**Status:** [ ] Planned

- Interactive shopping bag with quantity increment/decrement/remove and size switcher.
- Delivery address selection banner with pin/edit shortcuts.
- Coupon and discount code input.
- Detailed price breakdown: MRP total, discount savings, delivery fee (Free over ₹999), and final payable amount.
- Address management: form validation, default address toggle, pincode auto-lookup.
- Payment selection: Cash on Delivery (COD) and Online Demo Payment.
- Order success screen with animated checkmark, estimated delivery date, and order tracking shortcut.

---

## Step 6: Orders & Customer Profile
**Status:** [ ] Planned

- Customer order history with status timeline tracker (Placed -> Confirmed -> Shipped -> Delivered).
- Order cancellation flow for placed orders with refund/cancellation confirmation.
- Customer profile dashboard: personal details, saved addresses, measurement preferences, and admin dashboard link for authorized admins.
- Saved wishlist grid with quick move-to-bag capabilities.

---

## Step 7: Polish, Animation, & End-to-End QA
**Status:** [ ] Planned

- Visual polish: micro-interactions, spring physics, hero transitions, and responsive layout testing on multiple screen sizes.
- Performance audit: image caching, memory profiling, Firestore read/write quota validation.
- Complete regression test suite and production build validation.
