# Sports E-Commerce App — Flutter Design System

> Complete UI/UX reference derived from the sports app mockup.
> Use this as your single source of truth for colors, typography, spacing, components, and patterns.

---

## 1. Color Palette

### Primary Colors

```dart
// lib/theme/app_colors.dart

class AppColors {
  // Primary brand color — used ONLY on CTAs, active nav, status badges
  static const Color primary        = Color(0xFF1F7A5E);  // Deep Teal
  static const Color primaryLight   = Color(0xFF26A87A);  // Lighter Teal (hover/accent)
  static const Color primaryTint    = Color(0xFFE8F5EF);  // Teal tint background

  // Background & Surfaces
  static const Color scaffoldBg     = Color(0xFFF2F2F0);  // Warm off-white page bg
  static const Color surfaceWhite   = Color(0xFFFFFFFF);  // Card white
  static const Color surfaceLight   = Color(0xFFF0F0EE);  // Search bar / input bg

  // Text
  static const Color textPrimary    = Color(0xFF1A1A1A);  // Headings / titles
  static const Color textBody       = Color(0xFF3D3D3A);  // Body copy
  static const Color textMuted      = Color(0xFF888780);  // Labels / secondary text
  static const Color textDisabled   = Color(0xFFB4B2A9);  // Disabled / placeholder

  // Semantic / accent
  static const Color wishlistRed    = Color(0xFFE64B4B);  // Heart icon (wishlisted)
  static const Color promoBlueBg    = Color(0xFF2D5CA8);  // Promo banner blue
  static const Color statusGreen    = Color(0xFF1F7A5E);  // "Ready for pickup" text
  static const Color divider        = Color(0xFFE5E5E3);  // Hairline dividers

  // Border
  static const Color borderDefault  = Color(0xFFE0DED8);  // Default card border
  static const Color borderStrong   = Color(0xFFB4B2A9);  // Chip / filter border
}
```

### Color Usage Rules

| Element | Color |
|---|---|
| Primary CTA button (filled) | `primary` (#1F7A5E) |
| Outline button (Add to cart) | `primary` stroke + text on white bg |
| Active nav icon + label | `primary` |
| Inactive nav icon + label | `textMuted` |
| Status badge text ("Ready for pickup") | `primary` |
| Wishlist heart (filled) | `wishlistRed` |
| Hero banner background | natural photo overlay |
| Promo banner | `promoBlueBg` |
| Page background | `scaffoldBg` |
| Cards | `surfaceWhite` |
| Search bar background | `surfaceLight` |
| Body text | `textBody` |
| Section headings | `textPrimary` |
| Secondary / label text | `textMuted` |
| Dividers | `divider` |

---

## 2. Typography

### Font Family

Use the system default sans-serif stack, which resolves to:
- **iOS** → SF Pro Text / SF Pro Display
- **Android** → Roboto
- **Web/Desktop** → Inter (if targeting Flutter Web)

```dart
// pubspec.yaml — only needed if using a custom font like Inter
// fonts:
//   - family: Inter
//     fonts:
//       - asset: assets/fonts/Inter-Regular.ttf
//       - asset: assets/fonts/Inter-Medium.ttf   weight: 500
//       - asset: assets/fonts/Inter-SemiBold.ttf weight: 600
//       - asset: assets/fonts/Inter-Bold.ttf     weight: 700
```

### Text Style Scale

```dart
// lib/theme/app_text_styles.dart

import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextStyles {
  // Hero heading — "Level Up Your Game"
  static const TextStyle heroHeading = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    height: 1.2,
    letterSpacing: -0.3,
  );

  // Hero subheading — "Shop top-rated gear..."
  static const TextStyle heroSub = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Colors.white70,
    height: 1.5,
  );

  // Screen/section title — "Men's Training Essentials", "Category"
  static const TextStyle sectionTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: -0.2,
  );

  // Product name — "FlexDry Muscle Tank"
  static const TextStyle productName = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  // Price — "$21.00 – $29.00"
  static const TextStyle price = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // Body / description
  static const TextStyle body = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textBody,
    height: 1.6,
  );

  // Feature chips — "Breathable", "Sweat wicking"
  static const TextStyle chipLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  // Bottom nav label
  static const TextStyle navLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
  );

  // Order summary key (left side)
  static const TextStyle summaryKey = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  // Order summary value (right side)
  static const TextStyle summaryValue = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  // Order total (bold row)
  static const TextStyle summaryTotal = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  // Badge / editor's pick
  static const TextStyle badgeLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: Colors.white,
    letterSpacing: 0.1,
  );

  // Status text — "Ready for pickup"
  static const TextStyle statusActive = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );

  // Greeting text — "Hi, Budiarti 👋"
  static const TextStyle greeting = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
}
```

---

## 3. Border Radius System

```dart
// lib/theme/app_radius.dart

class AppRadius {
  static const double circle    = 999;   // Fully circular — category avatars, nav icons
  static const double pill      = 50;    // CTA buttons, search bar, "View Bag", "Track Pickup"
  static const double card      = 12;    // Product cards, order summary container
  static const double chip      = 8;     // Filter chips, feature tags
  static const double badge     = 4;     // Small status badges, "Editor's pick"
  static const double input     = 20;    // Search bar (slightly less than pill)
}
```

---

## 4. Spacing System

```dart
// lib/theme/app_spacing.dart

class AppSpacing {
  // Screen edge padding
  static const double screenH    = 16.0;   // Horizontal page padding (left + right)
  static const double screenV    = 20.0;   // Top/bottom safe area buffer

  // Section gaps
  static const double sectionGap = 24.0;   // Between major sections (Category, Promo, etc.)
  static const double itemGap    = 12.0;   // Between cards in a grid
  static const double rowGap     = 8.0;    // Between rows in order summary

  // Component internal padding
  static const double cardPad    = 12.0;   // Inside product cards
  static const double chipPadH   = 12.0;   // Horizontal padding inside chips
  static const double chipPadV   = 6.0;    // Vertical padding inside chips
  static const double btnHeight  = 48.0;   // Standard CTA button height
  static const double searchH    = 44.0;   // Search bar height

  // Touch target minimum
  static const double touchMin   = 44.0;   // Min tap area (iOS HIG + Material)
}
```

---

## 5. Theme Configuration

```dart
// lib/theme/app_theme.dart

import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.scaffoldBg,
    primaryColor: AppColors.primary,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      background: AppColors.scaffoldBg,
      surface: AppColors.surfaceWhite,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.scaffoldBg,
      elevation: 0,
      iconTheme: IconThemeData(color: AppColors.textPrimary),
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: 0.5,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceWhite,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.borderDefault, width: 0.5),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surfaceWhite,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textMuted,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
      selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
      unselectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: AppColors.primary, width: 1),
      ),
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      prefixIconColor: AppColors.textMuted,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary, width: 1.5),
        minimumSize: const Size(double.infinity, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceWhite,
      side: const BorderSide(color: AppColors.borderStrong, width: 0.8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      labelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.textBody,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    ),
  );
}
```

---

## 6. Icon System

### Icon Style Rules

- **Style:** Outline/thin stroke (≈1.5–2px stroke weight)
- **Package:** Use [`iconsax`](https://pub.dev/packages/iconsax) or [`hugeicons`](https://pub.dev/packages/hugeicons) — both offer consistent thin-outline sports/e-commerce icons
- **Active state:** Filled variant of the same icon (e.g. `Iconsax.home5` for filled, `Iconsax.home` for outline)
- **Color:** Active = `AppColors.primary`, Inactive = `AppColors.textMuted`
- **Size:** Nav bar icons = 22–24px, Inline icons = 18–20px

```yaml
# pubspec.yaml
dependencies:
  iconsax: ^0.0.8
  # OR
  hugeicons: ^0.0.7
```

### Icon Map

| Icon | Usage | Iconsax name |
|---|---|---|
| Home | Nav — home | `Iconsax.home` / `Iconsax.home5` (active) |
| Category/Grid | Nav — browse | `Iconsax.category` / `Iconsax.category5` |
| Shopping cart | Nav — cart | `Iconsax.shopping_cart` / `Iconsax.shopping_cart5` |
| User/Profile | Nav — profile | `Iconsax.user` / `Iconsax.user5` |
| More (dots) | Nav — more | `Iconsax.more` |
| Heart | Wishlist (outline / filled) | `Iconsax.heart` / `Iconsax.heart5` |
| Search | Search bar prefix | `Iconsax.search_normal` |
| Filter | Filter chip | `Iconsax.filter` |
| Location pin | "Choose location" | `Iconsax.location` |
| Back arrow | App bar back | `Iconsax.arrow_left` |
| Copy | Copy order ID | `Iconsax.copy` |
| Truck/Package | Track pickup | `Iconsax.truck` |

---

## 7. Component Patterns

### 7.1 Search Bar

```dart
TextField(
  decoration: InputDecoration(
    hintText: 'Search',
    prefixIcon: const Icon(Iconsax.search_normal, size: 20),
    // Uses InputDecorationTheme from AppTheme
  ),
)
```

### 7.2 Primary CTA Button (Full-width Filled Pill)

```dart
// "Track Pickup", "View Bag", "Add to cart" (bottom sheet)
SizedBox(
  width: double.infinity,
  height: 50,
  child: ElevatedButton(
    onPressed: () {},
    child: const Text('Track Pickup'),
  ),
)
```

### 7.3 Outline Button (Product Card CTA)

```dart
// "Add to cart" on product listing
SizedBox(
  width: double.infinity,
  height: 40,
  child: OutlinedButton(
    onPressed: () {},
    child: const Text('Add to cart'),
  ),
)
```

### 7.4 Filter Chip Row

```dart
SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Row(
    children: [
      FilterChip(label: Text('Filter ▾'), onSelected: (_) {}),
      const SizedBox(width: 8),
      FilterChip(label: Text('In stock'), onSelected: (_) {}),
      const SizedBox(width: 8),
      FilterChip(label: Text('Fast delivery'), onSelected: (_) {}),
    ],
  ),
)
```

### 7.5 Editor's Pick Badge

```dart
Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  decoration: BoxDecoration(
    color: AppColors.primary,
    borderRadius: BorderRadius.circular(4),
  ),
  child: const Text(
    "Editor's pick",
    style: TextStyle(
      color: Colors.white,
      fontSize: 11,
      fontWeight: FontWeight.w600,
    ),
  ),
)
```

### 7.6 Wishlist Heart Button

```dart
GestureDetector(
  onTap: () => setState(() => isWishlisted = !isWishlisted),
  child: Icon(
    isWishlisted ? Iconsax.heart5 : Iconsax.heart,
    color: isWishlisted ? AppColors.wishlistRed : AppColors.textMuted,
    size: 20,
  ),
)
```

### 7.7 Product Card

```dart
Container(
  decoration: BoxDecoration(
    color: AppColors.surfaceWhite,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: AppColors.borderDefault, width: 0.5),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Image with optional badge overlay
      Stack(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Image.network(imageUrl, fit: BoxFit.cover),
          ),
          Positioned(top: 8, left: 8, child: EditorPickBadge()),
          Positioned(top: 8, right: 8, child: WishlistButton()),
        ],
      ),
      Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(productName, style: AppTextStyles.productName),
            const SizedBox(height: 2),
            Text(priceRange, style: AppTextStyles.price),
            const SizedBox(height: 4),
            // Feature chips row
            Row(children: [
              FeatureChip('Breathable'),
              const SizedBox(width: 4),
              FeatureChip('Sweat wicking'),
            ]),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {},
              child: const Text('Add to cart'),
            ),
          ],
        ),
      ),
    ],
  ),
)
```

### 7.8 Order Summary Row

```dart
// Single key-value row with hairline divider
Column(
  children: [
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Subtotal', style: AppTextStyles.summaryKey),
          Text('\$16.95', style: AppTextStyles.summaryValue),
        ],
      ),
    ),
    const Divider(height: 0.5, thickness: 0.5),
  ],
)
```

### 7.9 Status Badge (Order Screen)

```dart
Row(
  children: [
    Text('Ready for pickup', style: AppTextStyles.statusActive),
    const SizedBox(width: 12),
    Text('#84923 - TRN', style: AppTextStyles.summaryKey),
    const SizedBox(width: 4),
    Icon(Iconsax.copy, size: 16, color: AppColors.textMuted),
  ],
)
```

### 7.10 Category Scroll Row

```dart
SizedBox(
  height: 90,
  child: ListView.separated(
    scrollDirection: Axis.horizontal,
    itemCount: categories.length,
    separatorBuilder: (_, __) => const SizedBox(width: 16),
    itemBuilder: (_, i) => Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceWhite,
            border: Border.all(color: AppColors.borderDefault, width: 0.5),
          ),
          child: ClipOval(child: Image.asset(categories[i].image, fit: BoxFit.cover)),
        ),
        const SizedBox(height: 6),
        Text(categories[i].name, style: AppTextStyles.chipLabel),
      ],
    ),
  ),
)
```

---

## 8. Navigation Bar

```dart
BottomNavigationBar(
  currentIndex: _selectedIndex,
  onTap: (i) => setState(() => _selectedIndex = i),
  items: const [
    BottomNavigationBarItem(icon: Icon(Iconsax.home),    activeIcon: Icon(Iconsax.home5),    label: 'Home'),
    BottomNavigationBarItem(icon: Icon(Iconsax.category), activeIcon: Icon(Iconsax.category5), label: 'Browse'),
    BottomNavigationBarItem(icon: Icon(Iconsax.shopping_cart), activeIcon: Icon(Iconsax.shopping_cart5), label: 'Cart'),
    BottomNavigationBarItem(icon: Icon(Iconsax.user),    activeIcon: Icon(Iconsax.user5),    label: 'Profile'),
    BottomNavigationBarItem(icon: Icon(Iconsax.more),    label: 'More'),
  ],
  // Styled via BottomNavigationBarThemeData in AppTheme
)
```

---

## 9. Hero Banner

```dart
Container(
  height: 200,
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(16),
    image: DecorationImage(
      image: AssetImage('assets/images/hero_bg.jpg'),
      fit: BoxFit.cover,
    ),
  ),
  child: Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black.withOpacity(0.55)],
      ),
    ),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text('Level Up Your Game', style: AppTextStyles.heroHeading),
        Text('Shop top-rated gear to crush your next session', style: AppTextStyles.heroSub),
        const SizedBox(height: 12),
        Row(
          children: [
            _HeroPillButton('Explore Now', filled: true),
            const SizedBox(width: 10),
            _HeroPillButton("Editor's Pick", filled: false),
          ],
        ),
      ],
    ),
  ),
)
```

---

## 10. Design Principles to Follow

| Principle | Rule |
|---|---|
| **Color restraint** | Teal `#1F7A5E` appears ONLY on primary actions and active states — nowhere else |
| **No elevation / shadows** | All cards use `elevation: 0` + thin border. No `BoxShadow` in regular UI |
| **Whitespace first** | Section gaps 24px, screen padding 16px. Let space breathe |
| **One primary CTA per screen** | Filled teal button = ONE per screen. Other actions are outline |
| **Outline = explore, Filled = commit** | "Add to cart" on listing = outline. "Track Pickup" on summary = filled |
| **Radius encodes importance** | Pill = most important (CTAs). Circle = avatar/category. 12px = cards |
| **Typography hierarchy** | Size + weight + color — never boxes or heavy borders to separate sections |
| **Image-forward** | Product photography fills card top, text below — never compress the image |
| **Horizontal scroll affordance** | Clip last item at screen edge to signal scrollability |
| **Touch targets** | All interactive elements minimum 44×44px |

---

## 11. Recommended Packages

```yaml
# pubspec.yaml

dependencies:
  flutter:
    sdk: flutter
  iconsax: ^0.0.8               # Thin-outline icon set matching the app style
  google_fonts: ^6.2.1          # For Inter if not using system font
  cached_network_image: ^3.3.1  # Efficient image loading for product cards
  shimmer: ^3.0.0               # Loading skeleton for cards
  smooth_page_indicator: ^1.1.0 # Hero banner dot indicator
  go_router: ^13.0.0            # Navigation / deep linking

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
```

---

*Generated from UI/UX analysis of the Sports E-Commerce app mockup.*
*Last updated: June 2026*