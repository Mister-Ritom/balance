# Design System Specification

## 1. Overview & Creative North Star
### The Creative North Star: "The Tactile Ether"
This design system moves away from the rigid, industrial feel of traditional fintech applications toward a "Tactile Ether"—an interface that feels as soft as air but as tangible as fine stationery. It is a premium, AI-forward experience where complexity is dissolved into a series of organic, bento-style modules. 

The system breaks the "template" look through **intentional asymmetry** and **tonal depth**. Rather than using lines to define space, we use weight, scale, and soft-volume surfaces. This is an editorial approach to finance: large-scale typography acts as the anchor, while pastel-toned modules provide a rhythmic, playful secondary layer.

---

## 2. Colors
Our palette is rooted in a sophisticated off-white base, punctuated by a deep, dark blue primary, and a soft, fruit-inspired pastel spectrum.

### The Palette
- **Background & Base**: `#F8F9FA` (Neutral). This is our canvas. It should feel expansive and airy.
- **The Accents (Pastel Spectrum)**: 
    - **Deep Blue/Primary**: `#021A54` (Primary). Reserved for high-intent actions and key interactive elements.
    - **Peach/Secondary**: `#F0A08E` (Secondary). A supporting color for less prominent UI elements, chips, and secondary actions.
    - **Ocean/Tertiary**: `#90CAF9` (Tertiary). An additional accent color for highlights, badges, or decorative elements.
- **Neutral Hierarchy**: We use a range of `surface-container` tiers (Lowest to Highest) to define prominence without introducing new colors.

### The "No-Line" Rule
**Strict Mandate:** Designers are prohibited from using 1px solid borders for sectioning or card definition. Boundaries must be defined solely through:
1. **Background Shifts**: A `surface-container-lowest` card sitting on a `surface` background.
2. **Subtle Tonal Transitions**: Using `surface-container-low` to grouped related bento modules.

### Surface Hierarchy & Nesting
Treat the UI as a physical stack of semi-opaque materials. 
- **Base Level**: `surface` (#F8F9FA).
- **Secondary Level**: `surface-container-low` for large structural groupings.
- **Interactive Level**: `surface-container-lowest` (#FFFFFF) for the most interactive elements (e.g., individual transaction cards).

### The "Glass & Gradient" Rule
To elevate the "Soft UI" aesthetic, floating elements (like the Voice FAB) should utilize **Glassmorphism**. Use semi-transparent variants of `primary` or `surface` with a `backdrop-blur` of 20px+. Main CTA backgrounds should employ a subtle linear gradient (e.g., `primary` to `primary-fixed-dim`) to add "soul" and depth that prevents the UI from feeling flat or clinical.

---

## 3. Typography
We utilize a high-contrast pairing: **Plus Jakarta Sans** for authority and **Manrope** for utility.

- **Display (Plus Jakarta Sans, Bold)**: 
    - `display-lg` (3.5rem): Used for the primary "Hero Balance." It should feel massive and confident.
    - `display-sm` (2.25rem): For significant category totals.
- **Headline (Plus Jakarta Sans, Semi-Bold)**: 
    - `headline-md` (1.75rem): Used for Bento module titles.
- **Body (Manrope, Medium)**: 
    - `body-lg` (1rem): Standard transaction descriptions.
    - `body-sm` (0.75rem): Metadata, timestamps, and secondary labels.

**Editorial Intent:** Use extreme scale differences. A large balance next to a tiny, minimalist label creates a professional, "designed" look that standard, uniform sizing cannot achieve.

---

## 4. Elevation & Depth
In this design system, elevation is a feeling, not a drop-shadow effect.

- **The Layering Principle**: Depth is achieved by stacking. Place a `surface-container-lowest` card on a `surface-container-low` background to create a "lift" through color value rather than shadow.
- **Ambient Shadows**: Shadows are used sparingly for "floating" components (like the FAB). Use a 32px-64px blur with 4-6% opacity. The shadow color should be a tint of `on-surface` (#191C1D) rather than pure black.
- **The "Ghost Border"**: If a container sits on an identical color and needs definition, use a `outline-variant` at **10% opacity**. This creates a "suggestion" of a boundary.
- **Soft UI Softness**: Apply a maximum corner radius (equivalent to a `pill-shaped` element) to all major modules, aligning with the organic nature of the brand.

---

## 5. Components

### The Bento Module (Cards)
- **Style**: No borders. Background: `surface-container-lowest` or a specific pastel container (e.g., `tertiary-container`).
- **Radius**: `pill-shaped`.
- **Spacing**: Internal padding should use a `compact` spacing level, ensuring elements within are comfortable but not overly sparse.

### Voice-Interaction FAB
- **Color**: `primary` (#021A54).
- **Shape**: `full` (circular).
- **Detail**: Use a soft glow (diffused primary shadow) and a glassmorphic shimmer overlay.

### Buttons
- **Primary**: High-radius (`full`), using a subtle vertical gradient.
- **Secondary**: `surface-container-high` background with `on-surface` text. No border.

### Lists & Feeds
- **Rule**: **No Divider Lines.** 
- **Separation**: Use `1rem` vertical spacing between items. If items need distinct separation, use alternating `surface-container-low` backgrounds or "Ghost Borders" at 5% opacity.

### Category Icons
- **Visual Style**: Minimalist, monochromatic glyphs centered inside a pastel circle (e.g., a "burger" icon inside a Peach circle). The icon color should be a high-contrast version of the background (`on-secondary-container`).

---

## 6. Do's and Don'ts

### Do
- **DO** use white space as a structural element. If a screen feels "busy," increase the padding between bento modules.
- **DO** use the `9999px` radius for interactive chips and voice triggers to maintain the "Soft UI" theme.
- **DO** leverage the pastel palette for data visualization; charts should feel like soft gradients rather than hard-edged bars.

### Don't
- **DON'T** use pure black (#000000). Use `on-surface` (#191C1D) for all "black" text to maintain the soft, premium feel.
- **DON'T** use 1px borders. If you feel the need for a line, try a 4px vertical color block or a background shift instead.
- **DON'T** cram information. If a bento module has more than three lines of text, it should likely be split into two separate modules.
- **DON'T** use harsh, "Material 2" style shadows. If the shadow is clearly visible as a dark shape, it is too heavy. It should feel like a "whisper" of depth.